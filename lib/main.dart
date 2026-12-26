import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const TospikPdfApp());
}

enum ScanColorFilter {
  original('Hiçbiri', 'original'),
  photo('Fotoğraf', 'photo'),
  paper('Temiz renk', 'paper'),
  paperGray('Temiz gri', 'paper_gray'),
  document('Belge', 'document'),
  bw('Siyah-Beyaz', 'bw'),
  mono('Monokrom', 'mono');

  final String label;
  final String nativeKey;
  const ScanColorFilter(this.label, this.nativeKey);
}

class TextOverlayItem {
  final String text;
  final Offset normalizedPos;
  final double fontSize;
  final Color color;

  const TextOverlayItem({
    required this.text,
    required this.normalizedPos,
    this.fontSize = 18,
    this.color = const Color(0xFF111111),
  });
}

class ScannedPageEdit {
  final String sourcePath;
  final ScanColorFilter filter;
  final double contrast;
  final double brightness;
  final int rotateDeg;
  final bool distortionEnabled;
  final String? signaturePath;
  final String? watermarkText;
  final List<TextOverlayItem> textOverlays;

  const ScannedPageEdit({
    required this.sourcePath,
    this.filter = ScanColorFilter.document,
    this.contrast = 1.06,
    this.brightness = 0.0,
    this.rotateDeg = 0,
    this.distortionEnabled = false,
    this.signaturePath,
    this.watermarkText,
    this.textOverlays = const [],
  });

  ScannedPageEdit copyWith({
    String? sourcePath,
    ScanColorFilter? filter,
    double? contrast,
    double? brightness,
    int? rotateDeg,
    bool? distortionEnabled,
    String? signaturePath,
    bool clearSignature = false,
    String? watermarkText,
    bool clearWatermark = false,
    List<TextOverlayItem>? textOverlays,
  }) {
    return ScannedPageEdit(
      sourcePath: sourcePath ?? this.sourcePath,
      filter: filter ?? this.filter,
      contrast: contrast ?? this.contrast,
      brightness: brightness ?? this.brightness,
      rotateDeg: rotateDeg ?? this.rotateDeg,
      distortionEnabled: distortionEnabled ?? this.distortionEnabled,
      signaturePath: clearSignature ? null : (signaturePath ?? this.signaturePath),
      watermarkText: clearWatermark ? null : (watermarkText ?? this.watermarkText),
      textOverlays: textOverlays ?? this.textOverlays,
    );
  }
}

class TospikPdfApp extends StatefulWidget {
  const TospikPdfApp({super.key});

  @override
  State<TospikPdfApp> createState() => _TospikPdfAppState();
}

class _TospikPdfAppState extends State<TospikPdfApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _setDarkMode(bool enabled) {
    setState(() {
      _themeMode = enabled ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tospik PDF Dönüştürücü',
      themeMode: _themeMode,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFFE53935),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFFE53935),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: ConverterHomePage(
        isDarkMode: _themeMode == ThemeMode.dark,
        onDarkModeChanged: _setDarkMode,
      ),
    );
  }
}

class ToolSpec {
  final String id;
  final String label;
  final String shortLabel;
  final IconData icon;
  final Color color;
  final String category;

  const ToolSpec({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.color,
    required this.category,
  });
}

class _ToolInput {
  final String path;
  final String name;
  final int? size;
  const _ToolInput(this.path, this.name, this.size);
}

class ProcessedItem {
  final String path;
  final String name;
  final String tool;
  final String mimeType;
  final DateTime createdAt;
  final List<String> pagePreviewPaths;
  final bool isImageScan;

  ProcessedItem({
    required this.path,
    required this.name,
    required this.tool,
    required this.mimeType,
    required this.createdAt,
    this.pagePreviewPaths = const [],
    this.isImageScan = false,
  });

  String get ext {
    if (isImageScan) return 'JPG';
    final lower = name.toLowerCase();
    if (lower.endsWith('.docx')) return 'DOCX';
    if (lower.endsWith('.pdf')) return 'PDF';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'JPG';
    if (lower.endsWith('.txt')) return 'TXT';
    if (lower.endsWith('.pptx')) return 'PPTX';
    if (lower.endsWith('.xlsx')) return 'XLSX';
    if (lower.endsWith('.png')) return 'PNG';
    if (lower.endsWith('.webp')) return 'WEBP';
    return 'DOSYA';
  }
}

List<Offset> _readScanQuad(dynamic raw) {
  if (raw is! List || raw.length != 4) return const [];
  final pts = <Offset>[];
  for (final item in raw) {
    if (item is! List || item.length != 2 || item[0] is! num || item[1] is! num) return const [];
    pts.add(Offset((item[0] as num).toDouble(), (item[1] as num).toDouble()));
  }
  return _validScanQuad(pts) ? pts : const [];
}

class _CapturedScan {
  final String path;
  final List<Offset> corners;
  final bool liveFallback;
  final List<Offset> liveCorners;
  const _CapturedScan(this.path, this.corners, this.liveFallback, this.liveCorners);
}

class _ScanSessionSettings {
  bool autoScan = true;
  bool flashOff = false;
}

class ScanPageDraft {
  final String id;
  final String sourcePath;
  String? processedPreviewPath;
  String filter;
  int rotateDeg;
  double contrast;
  double brightness;
  bool distortionEnabled;
  String? watermarkText;
  String? signaturePath;
  List<TextOverlayItem> textOverlays;
  List<Offset> corners;
  final List<Offset> captureSeed;
  final bool captureFallback;
  final bool captureAnalyzed;

  ScanPageDraft({
    required this.id,
    required this.sourcePath,
    this.processedPreviewPath,
    this.filter = 'document',
    this.rotateDeg = 0,
    this.contrast = 1.08,
    this.brightness = -0.02,
    this.distortionEnabled = false,
    this.watermarkText,
    this.signaturePath,
    List<TextOverlayItem>? textOverlays,
    List<Offset>? corners,
    this.captureSeed = const [],
    this.captureFallback = false,
    this.captureAnalyzed = false,
  })  : textOverlays = textOverlays ?? const [],
        corners = corners ??
            const [
              Offset(0.06, 0.06),
              Offset(0.94, 0.06),
              Offset(0.94, 0.94),
              Offset(0.06, 0.94),
            ];

  ScanColorFilter get colorFilterEnum {
    switch (filter) {
      case 'original':
        return ScanColorFilter.original;
      case 'bw':
        return ScanColorFilter.bw;
      case 'mono':
        return ScanColorFilter.mono;
      case 'photo':
        return ScanColorFilter.photo;
      case 'paper':
        return ScanColorFilter.paper;
      case 'paper_gray':
        return ScanColorFilter.paperGray;
      default:
        return ScanColorFilter.document;
    }
  }

  ScannedPageEdit toEditModel() {
    return ScannedPageEdit(
      sourcePath: sourcePath,
      filter: colorFilterEnum,
      contrast: contrast,
      brightness: brightness,
      rotateDeg: rotateDeg,
      distortionEnabled: distortionEnabled,
      signaturePath: signaturePath,
      watermarkText: watermarkText,
      textOverlays: List<TextOverlayItem>.from(textOverlays),
    );
  }

  void applyEditModel(ScannedPageEdit edit) {
    filter = edit.filter.nativeKey;
    contrast = edit.contrast;
    brightness = edit.brightness;
    rotateDeg = ((edit.rotateDeg % 360) + 360) % 360;
    distortionEnabled = edit.distortionEnabled;
    signaturePath = edit.signaturePath;
    watermarkText = edit.watermarkText;
    textOverlays = List<TextOverlayItem>.from(edit.textOverlays);
  }
}

class _ConfettiParticle {
  final double angle;
  final double speed;
  final double size;
  final Color color;
  final double spin;

  const _ConfettiParticle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.color,
    required this.spin,
  });
}

typedef _AuthResult = ({String name, String email, String provider});

Map<String, dynamic> _normalizeExportResult(dynamic exportResult) {
  if (exportResult is String && exportResult.trim().isNotEmpty) {
    return {'pdfPath': exportResult.trim(), 'previewPaths': const <String>[]};
  }
  if (exportResult is Map) {
    String pdfPath = '';
    for (final k in const ['pdfPath', 'path', 'outputPath', 'filePath']) {
      final v = exportResult[k];
      if (v is String && v.trim().isNotEmpty) {
        pdfPath = v.trim();
        break;
      }
    }
    final rawPreviews = exportResult['previewPaths'];
    final previews = rawPreviews is List
        ? rawPreviews.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    return {'pdfPath': pdfPath, 'previewPaths': previews};
  }
  return {'pdfPath': '', 'previewPaths': const <String>[]};
}

const List<Offset> _fullScanFrame = [
  Offset(0, 0), Offset(1, 0), Offset(1, 1), Offset(0, 1),
];

bool _validScanQuad(List<Offset> pts) {
  if (pts.length != 4 || pts.any((p) =>
      !p.dx.isFinite || !p.dy.isFinite ||
      p.dx < 0 || p.dx > 1 || p.dy < 0 || p.dy > 1)) return false;
  double twiceArea = 0;
  for (var i = 0; i < 4; i++) {
    final a = pts[i], b = pts[(i + 1) % 4], c = pts[(i + 2) % 4];
    final ab = b - a, bc = c - b;
    if (ab.dx * bc.dy - ab.dy * bc.dx <= 0.00005 ||
        ab.distance < 0.008) return false;
    twiceArea += a.dx * b.dy - b.dx * a.dy;
  }
  return twiceArea > 0.001;
}

Rect _containRect(Size container, Size imageSize) {
  if (container.width <= 0 ||
      container.height <= 0 ||
      imageSize.width <= 0 ||
      imageSize.height <= 0) {
    return Offset.zero & container;
  }
  final scale = math.min(
    container.width / imageSize.width,
    container.height / imageSize.height,
  );
  final w = imageSize.width * scale;
  final h = imageSize.height * scale;
  final dx = (container.width - w) / 2.0;
  final dy = (container.height - h) / 2.0;
  return Rect.fromLTWH(dx, dy, w, h);
}

// Matches the Android color matrix used on the final image. Thumbnails start
// from an unfiltered crop instead of repeatedly filtering a processed image.
List<double> _matrixForFilter(String filter, double contrast, double brightness) {
  double saturation = 1, gain = 1, offset = 0;
  switch (filter) {
    case 'photo': gain = 1.06; offset = -8; break;
    // Approximate thumbnails only; native rendering uses local paper correction.
    case 'paper': gain = 1.18; offset = -10; break;
    case 'paper_gray': saturation = 0; gain = 1.18; offset = -10; break;
    case 'document': saturation = 0.15; gain = 1.25; offset = -22; break;
    case 'bw': saturation = 0; gain = 2.10; offset = -168; break;
    case 'mono': saturation = 0; gain = 2.85; offset = -245; break;
  }
  final c = contrast.clamp(0.6, 2.0);
  final adj = (brightness * 255).clamp(-64.0, 64.0);
  final weights = <double>[0.213, 0.715, 0.072];
  return <double>[
    for (var row = 0; row < 3; row++) ...[
      for (var col = 0; col < 3; col++)
        ((1 - saturation) * weights[col] + (row == col ? saturation : 0)) * gain * c,
      0.0, offset * c + adj,
    ],
    0.0, 0.0, 0.0, 1.0, 0.0,
  ];
}

class ConverterHomePage extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onDarkModeChanged;

  const ConverterHomePage({
    super.key,
    required this.isDarkMode,
    required this.onDarkModeChanged,
  });

  @override
  State<ConverterHomePage> createState() => _ConverterHomePageState();
}

class _ConverterHomePageState extends State<ConverterHomePage>
    with SingleTickerProviderStateMixin {
  static const MethodChannel _channel = MethodChannel('tospik/saf_picker');

  int currentTab = 0;
  String selectedTool = 'PDF -> Word';
  String toolCategory = 'Tümü';
  String searchQuery = '';
  int imageQuality = 75;
  String compressLevel = 'medium';
  String splitRange = '1-2';
  String _splitMode = 'ranges';
  String _splitChunk = '2';
  String _splitLimitMb = '5';
  bool _combineSplit = false;
  List<int> _splitSelectedPages = [];
  List<_PdfEditEntry>? _organizeEntries;
  String? _pageToolPath;
  String? _pageToolType;
  Future<int?>? _pageToolCount;
  String? _operationSummary;
  final Map<String, dynamic> _v43Settings = {};
  String createPdfTitle = 'Tospik Belge';
  String createPdfBody = '';
  final Map<String, dynamic> _v44Settings = {};
  String? lastOcrText;
  String filesFilter = 'Tümü';
  bool gridViewFiles = false;

  bool isSignedIn = false;
  String authProvider = 'none';
  String profileName = 'Yerel Kullanıcı';
  String profileEmail = 'cihaz-ici@tospik.app';
  bool askBeforeMobileData = true;
  String selectedAppLang = 'tr';
  Set<String> selectedOcrLangs = {'latin'};
  final Map<String,dynamic> _v45Settings = {};

  static const List<({String code, String name})> _ocrLanguages = [
    (code: 'tr', name: 'Türkçe'),
    (code: 'en', name: 'İngilizce'),
    (code: 'de', name: 'Almanca'),
    (code: 'fr', name: 'Fransızca'),
    (code: 'es', name: 'İspanyolca'),
    (code: 'it', name: 'İtalyanca'),
    (code: 'pt', name: 'Portekizce'),
    (code: 'ru', name: 'Rusça'),
    (code: 'ar', name: 'Arapça'),
    (code: 'ja', name: 'Japonca'),
    (code: 'ko', name: 'Korece'),
    (code: 'zh', name: 'Çince - Basitleştirilmiş'),
    (code: 'zh_tw', name: 'Çince - Geleneksel'),
    (code: 'nl', name: 'Flamanca'),
    (code: 'pl', name: 'Lehçe'),
    (code: 'sv', name: 'İsveççe'),
    (code: 'th', name: 'Tayca'),
    (code: 'uk', name: 'Ukraynaca'),
    (code: 'vi', name: 'Vietnamca'),
    (code: 'ms', name: 'Malayca'),
    (code: 'hi', name: 'Hintçe'),
    (code: 'id', name: 'Endonezce'),
    (code: 'el', name: 'Yunanca'),
    (code: 'bg', name: 'Bulgarca'),
    (code: 'ca', name: 'Katalanca'),
  ];

  final TextEditingController _splitController = TextEditingController(text: '1-2');
  final TextEditingController _createTitleController =
      TextEditingController(text: 'Tospik Belge');
  final TextEditingController _createBodyController = TextEditingController();

  List<String> selectedUris = [];
  List<ScanPageDraft> scanPages = [];
  int activeScanIndex = 0;
  int scannerSubTab = 0;
  bool fabMenuOpen = false;

  final Map<String, List<ScannedPageEdit>> _undoStacks = {};
  final Map<String, List<List<Offset>>> _cornerUndoStacks = {};

  String? selectedName;
  int? selectedSize;
  String? cachedPath;
  List<String> outputPaths = [];
  List<ProcessedItem> processedItems = [];
  List<ProcessedItem> _trashItems = [];
  final Set<String> _favorites = {};
  final Set<String> _fileSelection = {};
  bool _showTrash = false;
  bool _onlyFavorites = false;
  bool _onlyProcessed = false;
  bool _filesOverview = true;
  String _fileQuery = '';
  bool _toolSession = false;
  bool _indexReady = false;
  List<_ToolInput> _toolInputs = [];
  final Set<String> _favoriteTools = {'PDF Birleştir', 'PDF Ayır', 'PDF Sıkıştır', 'PDF -> Word'};


  bool isBusy = false;
  bool showProcessing = false;
  bool showCompleted = false;
  double progress = 0.0;
  String processingStage = 'Hazırlanıyor...';
  String statusMessage = 'Bir araç seç, dosya al veya canlı kamerayla tara.';
  Timer? _progressTimer;

  late final AnimationController _confettiController;
  late final List<_ConfettiParticle> _particles;

  static const Set<String> _extraToolIds = {"Resim Sıkıştır","PDF -> PowerPoint","PDF -> Excel","PowerPoint -> PDF","Excel -> PDF","JPG'e Dönüştür","JPG'den Dönüştür","Resmi Boyutlandır"};
  static const Set<String> _extraImages = {"JPG'e Dönüştür", "JPG'den Dönüştür", "Resmi Boyutlandır"};
  final Map<String, String> _extraValues = {};
  final Map<String,dynamic> _v46Options = {};
  bool _keepImageAspect = true;
  int _passwordRevision = 0;
  String _extraFormat = 'PNG';
  bool get _multiPick => {'PDF Birleştir', 'PDF Sıkıştır', 'Resim Sıkıştır', 'PDF Oluştur', 'JPG -> PDF'}.contains(selectedTool) || _extraImages.contains(selectedTool);

  final List<ToolSpec> tools = const [
    ToolSpec(id: 'PDF Birleştir', label: 'PDF Birleştir', shortLabel: 'PDF\nBirleştir', icon: Icons.merge_rounded, color: Color(0xFFE53935), category: 'PDF'),
    ToolSpec(id: 'PDF Ayır', label: 'PDF Ayır', shortLabel: 'PDF\nAyır', icon: Icons.call_split_rounded, color: Color(0xFFD81B60), category: 'PDF'),
    ToolSpec(id: 'PDF Sıkıştır', label: 'PDF Sıkıştır', shortLabel: 'PDF\nSıkıştır', icon: Icons.compress_rounded, color: Color(0xFF7CB342), category: 'PDF'),
    ToolSpec(id: 'PDF -> Word', label: 'PDF -> Word', shortLabel: 'PDF\'den\nWord\'e', icon: Icons.description_rounded, color: Color(0xFF1E88E5), category: 'Dönüştür'),
    ToolSpec(id: 'Word -> PDF', label: 'Word -> PDF', shortLabel: 'Word\'den\nPDF\'ye', icon: Icons.picture_as_pdf_rounded, color: Color(0xFF1565C0), category: 'Dönüştür'),
    ToolSpec(id: 'PDF -> JPG', label: 'PDF -> JPG', shortLabel: 'PDF\'den\nJPG\'ye', icon: Icons.photo_library_rounded, color: Color(0xFFF9A825), category: 'Görsel'),
    ToolSpec(id: 'JPG -> PDF', label: 'JPG -> PDF', shortLabel: 'JPG\'den\nPDF\'ye', icon: Icons.image_rounded, color: Color(0xFFFB8C00), category: 'Görsel'),
    ToolSpec(id: 'PDF Döndür', label: 'PDF Döndür', shortLabel: 'PDF\'yi\nDöndür', icon: Icons.rotate_right_rounded, color: Color(0xFF8E24AA), category: 'PDF'),
    ToolSpec(id: 'Sayfa Numaraları', label: 'Sayfa Numaraları', shortLabel: 'Sayfa\nNumaraları', icon: Icons.format_list_numbered_rounded, color: Color(0xFF5E35B1), category: 'PDF'),
    ToolSpec(id: 'Filigran', label: 'Filigran', shortLabel: 'Filigran\nEkle', icon: Icons.branding_watermark_rounded, color: Color(0xFFC2185B), category: 'PDF'),
    ToolSpec(id: 'PDF İmzala', label: 'PDF İmzala', shortLabel: 'PDF\nİmzala', icon: Icons.draw_rounded, color: Color(0xFF283593), category: 'PDF'),
    ToolSpec(id: 'OCR PDF', label: 'OCR PDF', shortLabel: 'OCR\nPDF', icon: Icons.document_scanner_rounded, color: Color(0xFF2E7D32), category: 'Dönüştür'),
    ToolSpec(id: 'PDF Oluştur', label: 'PDF Oluştur', shortLabel: 'PDF\nOluştur', icon: Icons.note_add_rounded, color: Color(0xFFEF6C00), category: 'PDF'),
    ToolSpec(id: 'TXT Dışa Aktar', label: 'TXT Dışa Aktar', shortLabel: 'TXT\nAktar', icon: Icons.text_snippet_rounded, color: Color(0xFF00897B), category: 'Dönüştür'),
    ToolSpec(id: 'Resim Sıkıştır', label: 'Resim Sıkıştır', shortLabel: 'Resim\nSıkıştır', icon: Icons.photo_size_select_small_rounded, color: Color(0xFF43A047), category: 'Görsel'),
    ToolSpec(id: "PDF -> PowerPoint", label: "PDF’den PowerPoint’e", shortLabel: "PDF’den PowerPoint’e", icon: Icons.slideshow, color: Color(0xFFE76F51), category: "Dönüştür"),
    ToolSpec(id: "PDF -> Excel", label: "PDF’den Excel’e", shortLabel: "PDF’den Excel’e", icon: Icons.table_chart, color: Color(0xFF388E3C), category: "Dönüştür"),
    ToolSpec(id: "PowerPoint -> PDF", label: "PowerPoint’ten PDF’ye", shortLabel: "PowerPoint’ten PDF’ye", icon: Icons.picture_as_pdf, color: Color(0xFFE76F51), category: "Dönüştür"),
    ToolSpec(id: "Excel -> PDF", label: "Excel’den PDF’ye", shortLabel: "Excel’den PDF’ye", icon: Icons.table_chart, color: Color(0xFF388E3C), category: "Dönüştür"),
    ToolSpec(id: "PDF'yi Düzenle", label: "PDF’yi Düzenle", shortLabel: "PDF’yi Düzenle", icon: Icons.edit, color: Color(0xFF8E24AA), category: "PDF"),
    ToolSpec(id: "PDF Kilidini Aç", label: "PDF Kilidini Aç", shortLabel: "PDF Kilidini Aç", icon: Icons.lock_open, color: Color(0xFF1565C0), category: "PDF"),
    ToolSpec(id: "PDF'yi Koru", label: "PDF’yi Koru", shortLabel: "PDF’yi Koru", icon: Icons.lock, color: Color(0xFF1565C0), category: "PDF"),
    ToolSpec(id: "PDF Organize Et", label: "PDF Organize Et", shortLabel: "PDF Organize Et", icon: Icons.reorder, color: Color(0xFFE53935), category: "PDF"),
    ToolSpec(id: "PDF'yi Onar", label: "PDF’yi Onar", shortLabel: "PDF’yi Onar", icon: Icons.build, color: Color(0xFF43A047), category: "PDF"),
    ToolSpec(id: "PDF -> PDF/A", label: "PDF → PDF/A", shortLabel: "PDF → PDF/A", icon: Icons.archive, color: Color(0xFF00897B), category: "Dönüştür"),
    ToolSpec(id: "PDF'yi Kırp", label: "PDF’yi Kırp", shortLabel: "PDF’yi Kırp", icon: Icons.crop, color: Color(0xFF8E24AA), category: "PDF"),
    ToolSpec(id: "JPG'e Dönüştür", label: "JPG’ye Dönüştür", shortLabel: "JPG’ye Dönüştür", icon: Icons.image, color: Color(0xFF1E88E5), category: "Görsel"),
    ToolSpec(id: "JPG'den Dönüştür", label: "JPG’den Dönüştür", shortLabel: "JPG’den Dönüştür", icon: Icons.photo_library, color: Color(0xFF1E88E5), category: "Görsel"),
    ToolSpec(id: "Resmi Boyutlandır", label: "Resmi Boyutlandır", shortLabel: "Resmi Boyutlandır", icon: Icons.aspect_ratio, color: Color(0xFF00897B), category: "Görsel"),
    ToolSpec(id: "Metinden DOCX", label: "Metinden DOCX", shortLabel: "Metinden DOCX", icon: Icons.description, color: Color(0xFF1565C0), category: "Dönüştür"),
  ];

  Future<List<Offset>> _detectCornersForPath(String path, {List<Offset> seed = const [], bool partialGallery = false}) async {
    try {
      final res = await _channel.invokeListMethod<dynamic>(
        'detectDocumentCorners',
        {'path': path, 'partialGallery': partialGallery, if (_validScanQuad(seed)) 'seed': seed.map((c) => [c.dx,c.dy]).toList()},
      );
      return _readScanQuad(res);
    } catch (_) {}
    return <Offset>[];
  }

  Future<String?> _renderCroppedPreview(ScanPageDraft draft, {int? maxSide}) async {
    try {
      final outPath = await _channel.invokeMethod<String>(
        'cropPreviewPage',
        {
          'maxSide': maxSide ?? 2000,
          'path': draft.sourcePath,
          'filter': draft.filter,
          'rotateDeg': ((draft.rotateDeg % 360) + 360) % 360,
          'contrast': draft.contrast,
          'brightness': draft.brightness,
          'distortionEnabled': draft.distortionEnabled,
          'corners': draft.corners
              .map((c) => [c.dx.clamp(0.0, 1.0), c.dy.clamp(0.0, 1.0)])
              .toList(),
        },
      );
      if (outPath != null && outPath.isNotEmpty && File(outPath).existsSync()) {
        return outPath;
      }
    } catch (_) {}
    return null;
  }

  String _tr(String key) {
    final lang = selectedAppLang;
    const dict = <String, Map<String, String>>{
      'home': {'tr': 'Ana Sayfa', 'de': 'Startseite', 'en': 'Home'},
      'files': {'tr': 'Dosyalar', 'de': 'Dateien', 'en': 'Files'},
      'tools': {'tr': 'Araçlar', 'de': 'Werkzeuge', 'en': 'Tools'},
      'scanner': {'tr': 'Tarayıcı', 'de': 'Scanner', 'en': 'Scanner'},
      'settings': {'tr': 'Ayarlar', 'de': 'Einstellungen', 'en': 'Settings'},
      'sign_in_or_up': {'tr': 'Oturum aç veya kaydol', 'de': 'Anmelden oder registrieren', 'en': 'Sign in or sign up'},
      'account': {'tr': 'Hesap', 'de': 'Konto', 'en': 'Account'},
      'subscription': {'tr': 'Mevcut abonelik', 'de': 'Aktuelles Abo', 'en': 'Current plan'},
      'free': {'tr': 'Ücretsiz', 'de': 'Kostenlos', 'en': 'Free'},
      'restore_purchases': {'tr': 'Satın alımları geri yükle', 'de': 'Käufe wiederherstellen', 'en': 'Restore purchases'},
      'preferences': {'tr': 'Tercihler', 'de': 'Einstellungen', 'en': 'Preferences'},
      'mobile_data': {'tr': 'Mobil veri kullanmadan önce sor', 'de': 'Vor Mobilfunknutzung fragen', 'en': 'Ask before using mobile data'},
      'dark_mode': {'tr': 'Gece modu', 'de': 'Dunkelmodus', 'en': 'Dark mode'},
      'app_lang': {'tr': 'Uygulama dili', 'de': 'App-Sprache', 'en': 'App language'},
      'ocr_lang': {'tr': 'OCR dili', 'de': 'OCR-Sprache', 'en': 'OCR language'},
      'clear_cache': {'tr': 'Önbelleği Temizle', 'de': 'Cache leeren', 'en': 'Clear cache'},
      'clear_cache_sub': {'tr': 'Geçici tarama, imza ve çıktı dosyalarını sil', 'de': 'Temporäre Scan-, Signatur- und Ausgabedateien löschen', 'en': 'Delete temporary scan, signature, and output files'},
      'more': {'tr': 'Daha Fazlası', 'de': 'Mehr', 'en': 'More'},
      'terms': {'tr': 'Şartlar ve Koşullar', 'de': 'AGB', 'en': 'Terms & Conditions'},
      'privacy': {'tr': 'Gizlilik Politikası', 'de': 'Datenschutz', 'en': 'Privacy Policy'},
      'about': {'tr': 'Hakkımızda', 'de': 'Über uns', 'en': 'About'},
      'support': {'tr': 'Yardım / İletişim', 'de': 'Hilfe / Kontakt', 'en': 'Help / Contact'},
      'share_app': {'tr': 'Uygulamayı Paylaş', 'de': 'App teilen', 'en': 'Share App'},
      'logout': {'tr': 'Çıkış', 'de': 'Abmelden', 'en': 'Sign out'},
    };
    final entry = dict[key];
    if (entry == null) return key;
    return entry[lang] ?? entry['en'] ?? entry['tr']!;
  }

  @override
  void initState() {
    super.initState();
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    const palette = [
      Color(0xFF34C759),
      Color(0xFFE53935),
      Color(0xFF1E88E5),
      Color(0xFFFFB300),
      Color(0xFF8E24AA),
    ];
    final rng = math.Random(42);
    _particles = List.generate(28, (i) {
      return _ConfettiParticle(
        angle: (i / 28) * math.pi * 2 + (rng.nextDouble() - 0.5) * 0.25,
        speed: 85 + rng.nextDouble() * 115,
        size: 6 + rng.nextDouble() * 6,
        color: palette[i % palette.length],
        spin: (rng.nextDouble() - 0.5) * 8,
      );
    });
    _loadSettingsPrefs();
    _loadFileIndex();
  }

  Future<void> _loadSettingsPrefs() async {
    try {
      final prefs = await _channel.invokeMapMethod<String, dynamic>('loadSettingsPrefs');
      if (prefs == null || !mounted) return;
      setState(() {
        isSignedIn = prefs['isSignedIn'] as bool? ?? false;
        final prov = prefs['provider'] as String?;
        if (prov != null && prov.isNotEmpty) authProvider = prov;
        final name = prefs['profileName'] as String?;
        final email = prefs['profileEmail'] as String?;
        if (name != null && name.trim().isNotEmpty) profileName = name;
        if (email != null && email.trim().isNotEmpty) profileEmail = email;
        askBeforeMobileData = prefs['askBeforeMobileData'] as bool? ?? askBeforeMobileData;
        final appLang = prefs['appLang'] as String?;
        if (appLang != null && appLang.isNotEmpty) selectedAppLang = appLang;
        final langs = (prefs['ocrLangs'] as List?)?.cast<String>();
        if (langs != null && langs.isNotEmpty) {
          selectedOcrLangs = {_v45Script(langs.toSet())};
        }
        final dark = prefs['darkMode'] as bool?;
        if (dark != null && dark != widget.isDarkMode) {
          widget.onDarkModeChanged(dark);
        }
      });
    } catch (_) {}
  }

  Future<void> _saveSettingsPrefs() async {
    try {
      await _channel.invokeMethod<void>('saveSettingsPrefs', {
        'isSignedIn': isSignedIn,
        'provider': authProvider,
        'profileName': profileName,
        'profileEmail': profileEmail,
        'askBeforeMobileData': askBeforeMobileData,
        'appLang': selectedAppLang,
        'ocrLangs': selectedOcrLangs.toList(),
        'darkMode': widget.isDarkMode,
      });
    } catch (_) {}
  }

  Future<void> _signOut() async {
    setState(() {
      isSignedIn = false;
      authProvider = 'none';
      profileName = 'Yerel Kullanıcı';
      profileEmail = 'cihaz-ici@tospik.app';
    });
    await _saveSettingsPrefs();
  }

  Future<void> _shareApp() async {
    const shareText =
        'Tospik Tarayıcı & PDF ile belgelerini tara, düzenle, dönüştür ve PDF olarak paylaş!';
    try {
      await _channel.invokeMethod<void>('shareText', {'text': shareText});
    } catch (_) {
      await Clipboard.setData(const ClipboardData(text: shareText));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Paylaşım metni panoya kopyalandı.')),
      );
    }
  }

  Future<void> _openLoginPage() async {
    final result = await Navigator.push<_AuthResult>(
      context,
      MaterialPageRoute(
        builder: (_) => _LoginPage(
          channel: _channel,
          currentName: profileName,
          currentEmail: profileEmail,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      isSignedIn = true;
      authProvider = result.provider;
      profileName = result.name;
      profileEmail = result.email;
    });
    await _saveSettingsPrefs();
  }

  Future<void> _openSupportPage() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => _SupportFormPage(
          channel: _channel,
          defaultName: isSignedIn ? profileName : '',
          defaultEmail: isSignedIn ? profileEmail : '',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _confettiController.dispose();
    _splitController.dispose();
    _createTitleController.dispose();
    _createBodyController.dispose();
    super.dispose();
  }

  void _startProgressSimulation(String tool) {
    _progressTimer?.cancel();
    setState(() {
      showProcessing = true;
      showCompleted = false;
      fabMenuOpen = false;
      progress = 0.08;
      processingStage = '$tool başlatılıyor...';
    });

    if (_toolSession) {
      setState(() => processingStage = 'Dosyalar işleniyor. Bu işlem belgenin boyutuna göre sürebilir.');
      return;
    }
    _progressTimer = Timer.periodic(const Duration(milliseconds: 180), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (progress < 0.92) {
          progress = (progress + 0.045).clamp(0.0, 0.92);
          if (progress < 0.35) {
            processingStage = 'Sayfalar okunuyor...';
          } else if (progress < 0.72) {
            processingStage = 'Perspektif ve filtreler uygulanıyor...';
          } else {
            processingStage = 'Kaydediliyor...';
          }
        }
      });
    });
  }

  void _finishProgress({required bool success}) {
    _progressTimer?.cancel();
    if (!mounted) return;
    setState(() {
      progress = success ? 1.0 : 0.0;
      showProcessing = false;
      showCompleted = success;
      isBusy = false;
      if (success) _toolSession = false;
    });
    if (success) {
      _confettiController.forward(from: 0);
    }
  }

  String _mimeForTool(String tool) {
    if (tool == 'PowerPoint -> PDF') return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
    if (tool == 'Excel -> PDF') return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    if (_extraImages.contains(tool)) return 'image/*';
    if (tool == 'Word -> PDF') {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    if (tool == 'JPG -> PDF' || tool == 'Resim Sıkıştır') {
      return 'image/*';
    }
    return 'application/pdf';
  }

  String _formatSize(int? bytes) {
    if (bytes == null || bytes <= 0) return 'bilinmiyor';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  ProcessedItem? _itemForPath(String path) {
    for (final item in processedItems) {
      if (item.path == path) return item;
    }
    return null;
  }

  String _fileNameFromPath(String path) {
    final parts = path.split('/');
    return parts.isEmpty ? 'cikti' : parts.last;
  }

  String _mimeForPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.bmp')) return 'image/bmp';
    if (lower.endsWith('.heic') || lower.endsWith('.heif')) return 'image/heif';
    if (lower.endsWith('.pptx')) return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
    if (lower.endsWith('.xlsx')) return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    if (lower.endsWith('.txt')) return 'text/plain';
    if (lower.endsWith('.docx')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    return 'application/octet-stream';
  }

  String _mimeForPaths(List<String> paths) {
    if (paths.isEmpty) return 'application/octet-stream';
    final types = paths.map(_mimeForPath).toSet();
    if (types.length == 1) return types.first;
    return 'application/octet-stream';
  }

  String _formatDate(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}.${two(dt.month)}.${dt.year} ${two(dt.hour)}:${two(dt.minute)}';
  }

  Map<String, dynamic> _itemJson(ProcessedItem item) => {
    'path': item.path, 'name': item.name, 'tool': item.tool,
    'mime': item.mimeType, 'created': item.createdAt.toIso8601String(),
    'previews': item.pagePreviewPaths, 'imageScan': item.isImageScan,
  };

  List<ProcessedItem> _readItems(dynamic raw) {
    final result = <ProcessedItem>[];
    if (raw is! List) return result;
    for (final entry in raw) {
      try {
        final m = Map<String, dynamic>.from(entry as Map);
        final path = m['path'] as String;
        if (!File(path).existsSync()) continue;
        result.add(ProcessedItem(path: path, name: m['name'] as String,
          tool: m['tool'] as String, mimeType: m['mime'] as String,
          createdAt: DateTime.parse(m['created'] as String),
          pagePreviewPaths: ((m['previews'] as List?) ?? []).whereType<String>()
              .where((p) => File(p).existsSync()).toList(),
          isImageScan: m['imageScan'] == true));
      } catch (_) { /* Ignore malformed individual records. */ }
    }
    return result;
  }

  Future<void> _loadFileIndex() async {
    try {
      final raw = await _channel.invokeMethod<String>('loadFileIndex');
      if (!mounted) return;
      if (raw != null && raw.isNotEmpty) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        setState(() {
          processedItems = [...processedItems, ..._readItems(data['files'])];
          _trashItems = _readItems(data['trash']);
          _favorites.addAll(((data['favorites'] as List?) ?? []).whereType<String>());
          if (data['favoriteTools'] is List) {
            _favoriteTools
              ..clear()
              ..addAll((data['favoriteTools'] as List).whereType<String>());
          }
        });
      }
    } catch (e) {
      if (mounted) _notify('Dosya listesi okunamadı: $e');
    } finally {
      if (mounted) setState(() => _indexReady = true);
    }
  }

  Future<void> _persistFileIndex() async {
    if (!_indexReady) return;
    try {
      await _channel.invokeMethod<void>('saveFileIndex', {'index': jsonEncode({
        'files': processedItems.map(_itemJson).toList(),
        'trash': _trashItems.map(_itemJson).toList(),
        'favorites': _favorites.toList(),
        'favoriteTools': _favoriteTools.toList(),
      })});
    } catch (e) {
      if (mounted) _notify('Dosya listesi kaydedilemedi: $e');
    }
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _registerOutputs(
    List<String> paths,
    String tool, {
    List<String> pagePreviewPaths = const [],
    bool isImageScan = false,
    String? customName,
  }) async {
    if (paths.isEmpty) throw PlatformException(code: 'EMPTY_OUTPUT', message: 'Çıktı dosyası oluşmadı.');
    final all = [...paths, ...pagePreviewPaths];
    final archived = await _channel.invokeListMethod<String>('archiveDocuments', {
      'paths': all, 'names': [
        for (final path in paths) customName ?? _fileNameFromPath(path),
        for (final path in pagePreviewPaths) _fileNameFromPath(path),
      ],
    });
    if (archived == null || archived.length != all.length) {
      throw PlatformException(code: 'ARCHIVE_ERR', message: 'Belgeler kaydedilemedi.');
    }
    if (!mounted) return;
    final stored = archived.take(paths.length).toList();
    final previews = archived.skip(paths.length).toList();
    final now = DateTime.now();
    final added = stored.map((p) => ProcessedItem(
      path: p, name: customName ?? _fileNameFromPath(p), tool: tool,
      mimeType: _mimeForPath(p), createdAt: now,
      pagePreviewPaths: previews, isImageScan: isImageScan,
    )).toList();
    setState(() {
      outputPaths = stored;
      processedItems = [...added, ...processedItems];
    });
    await _persistFileIndex();
  }

  Future<bool> _ensureCameraPermission() async {
    try {
      final granted = await _channel.invokeMethod<bool>('requestCameraPermission');
      if (granted == true) return true;
      if (mounted) {
        setState(() => statusMessage = 'Kamera izni verilmedi.');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Canlı tarama için kamera izni gerekli.')),
        );
      }
      return false;
    } on PlatformException {
      return true;
    }
  }

  bool _scannerRouteActive = false;

  // The camera is remounted after each crop, so CameraX never runs behind
  // an image editor. The drafts and camera preferences stay in this session.
  Future<List<ScanPageDraft>> _captureScanSession(List<ScanPageDraft> existing) async {
    final added = <ScanPageDraft>[];
    if (!await _ensureCameraPermission() || !mounted) return added;
    final settings = _ScanSessionSettings();
    _CapturedScan? previous;
    while (mounted) {
      final captured = await Navigator.push<_CapturedScan>(context,
        MaterialPageRoute<_CapturedScan>(builder: (_) => _LiveCameraScannerPage(
          channel: _channel,
          pages: [...existing, ...added],
          settings: settings,
          previousLiveCorners: previous?.liveCorners ?? const [],
          waitForNext: previous != null,
        )));
      if (!mounted || captured == null || captured.path.isEmpty) break;
      previous = captured;
      final page = await _editScanPath(captured.path, captured: captured, cropOnly: true);
      if (!mounted) break;
      if (page != null) {
        added.add(page);
      } else {
        // A cancelled crop never enters the batch.
        try { await File(captured.path).delete(); } catch (_) {}
      }
    }
    return added;
  }

  Future<void> openLiveCameraScanner() async {
    if (isBusy || _scannerRouteActive) return;
    _scannerRouteActive = true;
    try {
      setState(() => fabMenuOpen = false);
      final pages = await _captureScanSession(const []);
      if (pages.isNotEmpty && mounted) await _reviewScanBatch(pages);
    } finally { _scannerRouteActive = false; }
  }

  Future<ScanPageDraft?> _editScanPath(String path, {
    ScanPageDraft? existing, _CapturedScan? captured, bool cropOnly = false,
    bool skipCrop = false,
  }) async {
    if (!mounted) return null;
    final draft = ScanPageDraft(
      id: existing?.id ?? '${DateTime.now().microsecondsSinceEpoch}',
      sourcePath: path,
      processedPreviewPath: existing?.processedPreviewPath,
      filter: existing?.filter ?? 'paper',
      contrast: existing?.contrast ?? 1.0,
      brightness: existing?.brightness ?? 0.0,
      corners: List<Offset>.of(existing?.corners ?? captured?.corners ?? const <Offset>[]),
      captureSeed: List<Offset>.of(existing?.captureSeed ?? captured?.corners ?? const <Offset>[]),
      captureFallback: existing == null && (captured?.liveFallback ?? false),
      captureAnalyzed: existing?.captureAnalyzed ?? (captured != null),
      distortionEnabled: existing?.distortionEnabled ?? (captured != null),
      rotateDeg: existing?.rotateDeg ?? 0,
      signaturePath: existing?.signaturePath,
      watermarkText: existing?.watermarkText,
      textOverlays: existing == null ? [] : List<TextOverlayItem>.of(existing.textOverlays),
    );

    if (!skipCrop) {
      final confirmedCorners = await Navigator.push<List<Offset>>(
        context,
        MaterialPageRoute(
          builder: (_) => _CornerCropStepPage(
            page: draft,
            onAutoDetect: () => _detectCornersForPath(draft.sourcePath, seed: draft.captureSeed, partialGallery: !draft.captureAnalyzed),
            onPrepare: cropOnly ? (corners) async {
              draft.corners = corners;
              draft.processedPreviewPath = await _renderCroppedPreview(draft);
              return draft.processedPreviewPath != null;
            } : null,
          ),
        ),
      );
      if (!mounted || confirmedCorners == null || !_validScanQuad(confirmedCorners)) return null;
      draft.corners = confirmedCorners;
    }
    if (cropOnly) return draft;

    final editedDraft = await Navigator.push<ScanPageDraft>(
      context,
      MaterialPageRoute(
        builder: (_) => _ScanPageEditorScreen(
          page: draft,
          onDetectCorners: () => _detectCornersForPath(draft.sourcePath, seed: draft.captureSeed, partialGallery: !draft.captureAnalyzed),
          onRenderCroppedPreview: _renderCroppedPreview,
        ),
      ),
    );
    if (!mounted || editedDraft == null) return null;

    return editedDraft;
  }

  Future<List<ScanPageDraft>> _pickScanGalleryPages() async {
    final pages = <ScanPageDraft>[];
    try {
      final uris = await _channel.invokeListMethod<String>('pickFiles',
        {'mimeType': 'image/*', 'allowMultiple': true});
      for (final uri in uris ?? <String>[]) {
        if (!mounted) break;
        final meta = await _channel.invokeMapMethod<String, dynamic>('getFileMeta', {'uri': uri});
        final path = meta?['cachedPath'] as String?;
        if (path == null || path.isEmpty) continue;
        final normalized = await _channel.invokeMethod<String>('normalizeScanImage', {'path': path});
        if (!mounted || normalized == null) break;
        final draft = await _editScanPath(normalized, cropOnly: true);
        if (draft != null) pages.add(draft);
      }
    } on PlatformException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message ?? e.code)));
    }
    return pages;
  }

  Future<void> pickGalleryForScanner() async {
    if (isBusy || _scannerRouteActive) return;
    _scannerRouteActive = true;
    try {
      setState(() => fabMenuOpen = false);
      final pages = await _pickScanGalleryPages();
      if (pages.isNotEmpty && mounted) await _reviewScanBatch(pages);
    } finally { _scannerRouteActive = false; }
  }

  Future<void> _reviewScanBatch(List<ScanPageDraft> pages) async {
    while (mounted) {
      final accepted = await Navigator.push<List<ScanPageDraft>>(context, MaterialPageRoute(
        builder: (_) => _ScanBatchPage(initialPages: pages, capture: _captureScanSession,
          gallery: _pickScanGalleryPages, edit: (draft) => _editScanPath(draft.sourcePath, existing: draft, skipCrop: true))));
      if (!mounted || accepted == null || accepted.isEmpty) return;
      pages = accepted;
      if (await _saveScanDraftWithDialog(pages)) return;
    }
  }

  Future<bool> _saveScanDraftWithDialog(List<ScanPageDraft> drafts) async {
    final defaultName = 'Belge ${processedItems.length + 1}';
    final saveCfg = await showDialog<_ScanSaveConfig>(
      context: context,
      builder: (_) => _ScanSaveDialog(defaultName: defaultName, pageCount: drafts.length),
    );
    if (saveCfg == null || !mounted) return false;

    setState(() => isBusy = true);
    _operationSummary = null;
    _startProgressSimulation(
      saveCfg.saveAsPdf ? 'PDF Olarak Kaydet' : 'Görsel Olarak Kaydet',
    );

    try {
      final payload = [
        for (final draft in drafts) {
          'path': draft.sourcePath,
          'filter': draft.filter,
          'rotateDeg': ((draft.rotateDeg % 360) + 360) % 360,
          'contrast': draft.contrast,
          'brightness': draft.brightness,
          'distortionEnabled': draft.distortionEnabled,
          'watermarkText': draft.watermarkText,
          'signaturePath': draft.signaturePath,
          'corners': draft.corners
              .map((c) => [c.dx.clamp(0.0, 1.0), c.dy.clamp(0.0, 1.0)])
              .toList(),
        }
      ];

      final rawOut = await _channel.invokeMethod<dynamic>(
        'exportScannedPdf',
        {
          'pages': payload,
          'docName': saveCfg.docName,
          'saveAsPdf': saveCfg.saveAsPdf,
        },
      );
      final normalized = _normalizeExportResult(rawOut);
      final pdfPath = normalized['pdfPath'] as String;
      final previews = normalized['previewPaths'] as List<String>;
      if ((saveCfg.saveAsPdf && pdfPath.isEmpty) || previews.length != drafts.length) {
        throw PlatformException(code: 'SCAN_PDF_ERR', message: 'Tarama çıktısı oluşturulamadı.');
      }
      final bestPreview = previews.first;

      if (!mounted) return false;
      if (saveCfg.saveAsPdf) {
        final list = pdfPath.isEmpty ? <String>[] : [pdfPath];
        await _registerOutputs(
          list,
          'Belge Tara',
          pagePreviewPaths: previews.isEmpty ? [bestPreview] : previews,
          isImageScan: false,
          customName: saveCfg.docName.toLowerCase().endsWith('.pdf') ? saveCfg.docName : '${saveCfg.docName}.pdf',
        );
        setState(() {
          scannerSubTab = 1;
          currentTab = 3;
          filesFilter = 'PDF';
          statusMessage = '${drafts.length} sayfa tek PDF olarak kaydedildi.';
        });
      } else {
        await _registerOutputs(
          previews,
          'Taranan Görsel',
          isImageScan: true,
        );
        setState(() {
          scannerSubTab = 0;
          currentTab = 3;
          filesFilter = 'JPG';
        });
      }
      _finishProgress(success: true);
      return true;
    } on PlatformException catch (e) {
      if (!mounted) return false;
      _finishProgress(success: false);
      setState(() => statusMessage = 'Kaydetme hatası: ${e.message ?? e.code}');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(statusMessage)));
      return false;
    } catch (e) {
      if (!mounted) return false;
      _finishProgress(success: false);
      setState(() => statusMessage = 'Kaydetme hatası: $e');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(statusMessage)));
      return false;
    }
  }

  Future<void> _openScanDocumentDetail(ProcessedItem item) async {
    var activeItem = item;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => _ScanDocumentDetailPage(
          item: item,
          channel: _channel,
          onOpenFile: () => openItem(activeItem),
          onShareFile: () => sharePaths([activeItem.path]),
          onSaveFile: () => savePaths([activeItem.path]),
          onAddPageFromCamera: openLiveCameraScanner,
          onRenamed: (newPath, newName) {
            if (!mounted) return;
            final idx = processedItems.indexOf(activeItem);
            if (idx == -1) return;
            setState(() {
              if (_favorites.remove(activeItem.path)) _favorites.add(newPath);
              activeItem = ProcessedItem(
                path: newPath, name: newName, tool: item.tool, mimeType: item.mimeType,
                createdAt: item.createdAt, pagePreviewPaths: item.pagePreviewPaths,
                isImageScan: item.isImageScan,
              );
              processedItems[idx] = activeItem;
            });
            _persistFileIndex();
          },
        ),
      ),
    );
  }



  Future<void> openItem(ProcessedItem item) async {
    if (isBusy) return;
    try {
      await _channel.invokeMethod<void>(
        'openFile',
        {'sourcePath': item.path, 'mimeType': item.mimeType},
      );
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        statusMessage =
            'Dosya açılamadı (${e.message ?? e.code}). İndir veya Paylaş kullanabilirsin.';
      });
    }
  }

  void _syncToolInputs() {
    selectedUris = _toolInputs.map((f) => Uri.file(f.path).toString()).toList();
    selectedName = _toolInputs.isEmpty ? null : _toolInputs.first.name;
    selectedSize = _toolInputs.isEmpty ? null : _toolInputs.first.size;
    cachedPath = _toolInputs.isEmpty ? null : _toolInputs.first.path;
    if (_pageToolPath != cachedPath || _pageToolType != selectedTool) {
      _v44Settings.clear();
      _pageToolPath = cachedPath;
      _pageToolType = selectedTool;
      _splitSelectedPages = [];
      _organizeEntries = null;
      _pageToolCount = cachedPath != null && {'PDF Ayır', 'PDF Organize Et'}.contains(selectedTool)
        ? _readPageCount(cachedPath!) : null;
    }
  }

  Future<int?> _readPageCount(String path) async {
    try { return await _channel.invokeMethod<int>('pdfReaderInfo', {'path': path}); }
    catch (_) { return null; }
  }

  Future<void> _selectSplitPages() async {
    final path = cachedPath;
    final count = await _pageToolCount;
    if (!mounted || path == null || path != cachedPath || count == null || count < 1) {
      if (mounted) _notify('PDF sayfaları okunamadı.');
      return;
    }
    final result = await Navigator.push<List<int>>(context, MaterialPageRoute(
      builder: (_) => _SplitPagePicker(channel: _channel, path: path, count: count,
        initial: _splitSelectedPages, removing: _splitMode == 'remove')));
    if (result != null && mounted && cachedPath == path) {
      setState(() { _splitSelectedPages = result; statusMessage = ''; });
    }
  }

  Future<List<_PdfEditEntry>> _pickOrganizePages() async {
    final files = await _pickInputs('application/pdf', true);
    final entries = <_PdfEditEntry>[];
    for (final file in files) {
      final count = await _readPageCount(file.path);
      if (count == null || count < 1) throw StateError('${file.name} okunamadı.');
      for (var i = 0; i < count; i++) {
        entries.add(_PdfEditEntry(id: 0, path: file.path, name: file.name, index: i));
      }
    }
    return entries;
  }

  Future<void> _openOrganizeEditor() async {
    if (isBusy || !_toolSession || selectedTool != 'PDF Organize Et') return;
    final path = cachedPath;
    final count = await _pageToolCount;
    if (!mounted || path == null || path != cachedPath || count == null || count < 1) {
      if (mounted) _notify('PDF sayfaları okunamadı.');
      return;
    }
    final initial = _organizeEntries ?? [
      for (var i = 0; i < count; i++) _PdfEditEntry(id: i + 1, path: path,
        name: selectedName ?? 'Belge.pdf', index: i),
    ];
    final result = await Navigator.push<List<_PdfEditEntry>>(context, MaterialPageRoute(
      builder: (_) => _OrganizePdfEditor(channel: _channel, initial: initial, onAddPdf: _pickOrganizePages)));
    if (result != null && mounted && cachedPath == path) {
      setState(() { _organizeEntries = result; statusMessage = ''; });
    }
  }

  Future<void> _activateTool(String id, {List<ProcessedItem> fromFiles = const []}) async {
    if (isBusy || !_indexReady) return;
    setState(() {
      currentTab = 2;
      _toolSession = true;
      _extraValues.clear();
      _v46Options.clear();
      _v43Settings.clear();
      if (id == 'Filigran') _v43Settings.addAll({'kind': 'text', 'text': 'TOSPİK', 'position': 'middle_center', 'size': 40, 'opacity': 30, 'angle': 35});
      _passwordRevision++;
      selectedTool = id;
      _operationSummary = null;
      _pageToolPath = null;
      _pageToolType = null;
      _splitMode = 'ranges';
      _combineSplit = false;
      splitRange = '1-2';
      _splitController.text = splitRange;
      _splitChunk = '2';
      _splitLimitMb = '5';
      if (id == 'PDF Oluştur' || id == 'Metinden DOCX') {
        createPdfTitle = 'Tospik Belge'; createPdfBody = '';
        _createTitleController.text = createPdfTitle; _createBodyController.clear();
      }
      _v44Settings.clear();
      _v45Settings.clear();
      _toolInputs = fromFiles.map((f) => _ToolInput(f.path, f.name, File(f.path).existsSync() ? File(f.path).lengthSync() : null)).toList();
      _syncToolInputs();
      outputPaths = [];
      lastOcrText = null;
      statusMessage = '';
    });
    // These are creation tools, so their text editor opens without a file picker.
    if (fromFiles.isEmpty && id != 'PDF Oluştur' && id != 'Metinden DOCX') {
      await pickFileNative(initial: true);
    } else if (fromFiles.isNotEmpty && id == 'PDF Organize Et') {
      await _openOrganizeEditor();
    }
  }

  void _closeTool() {
    if (isBusy) return;
    setState(() {
      _toolSession = false;
      _toolInputs = [];
      _syncToolInputs();
      _extraValues.clear();
      _v46Options.clear();
      _v44Settings.clear();
      statusMessage = '';
    });
  }

  Future<List<_ToolInput>> _pickInputs(String mime, bool multiple, {String startLocation = 'default'}) async {
    final uris = await _channel.invokeListMethod<String>('pickFiles', {
      'mimeType': mime, 'allowMultiple': multiple, 'startLocation': startLocation,
    });
    final items = <_ToolInput>[];
    for (final uri in (uris ?? const <String>[]).where((u) => u.isNotEmpty)) {
      final meta = await _channel.invokeMapMethod<String, dynamic>('getFileMeta', {'uri': uri});
      final path = meta?['cachedPath'] as String?;
      if (path == null || !await File(path).exists()) {
        throw PlatformException(code: 'NO_FILE', message: 'Seçilen dosya okunamadı.');
      }
      items.add(_ToolInput(path, meta?['name'] as String? ?? _fileNameFromPath(path),
        (meta?['size'] as num?)?.toInt()));
    }
    return items;
  }

  Future<void> pickFileNative({bool append = false, bool initial = false}) async {
    if (isBusy) return;
    setState(() => isBusy = true);
    try {
      final inputs = await _pickInputs(selectedTool == 'PDF Oluştur' ? 'image/*' : _mimeForTool(selectedTool), _multiPick);
      if (!mounted) return;
      setState(() {
        isBusy = false;
        if (inputs.isEmpty) {
          if (initial) _toolSession = false;
          return;
        }
        _toolInputs = append ? [..._toolInputs, ...inputs] : inputs;
        _syncToolInputs();
        outputPaths = [];
        statusMessage = '';
      });
      if (inputs.isNotEmpty && selectedTool == 'PDF Organize Et') await _openOrganizeEditor();
    } catch (e) {
      if (!mounted) return;
      setState(() { isBusy = false; statusMessage = 'Dosya seçilemedi: $e'; });
      _notify(statusMessage);
    }
  }

  Future<void> _pickSavedFiles() async {
    if (isBusy) return;
    final mime = selectedTool == 'PDF Oluştur' ? 'image/*' : _mimeForTool(selectedTool);
    final choices = processedItems.where((i) => File(i.path).existsSync() &&
      (mime == 'image/*' ? i.mimeType.startsWith('image/') : i.mimeType == mime)).toList();
    final selected = <String>{};
    final result = await showModalBottomSheet<List<ProcessedItem>>(
      context: context, isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, update) => SafeArea(
        child: SizedBox(height: MediaQuery.sizeOf(ctx).height * .7, child: Column(children: [
          const Padding(padding: EdgeInsets.all(14), child: Text('Tospik belgelerim', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
          Expanded(child: choices.isEmpty ? const Center(child: Text('Uygun belge bulunamadı.')) :
            ListView.builder(itemCount: choices.length, itemBuilder: (_, i) {
              final item = choices[i];
              return CheckboxListTile(value: selected.contains(item.path), title: Text(item.name),
                onChanged: (v) => update(() {
                  if (v == true) {
                    if (!_multiPick) selected.clear();
                    selected.add(item.path);
                  } else {
                    selected.remove(item.path);
                  }
                }));
            })),
          Padding(padding: const EdgeInsets.all(14), child: FilledButton(
            onPressed: selected.isEmpty ? null : () => Navigator.pop(ctx, choices.where((i) => selected.contains(i.path)).toList()),
            child: Text('Ekle (${selected.length})'))),
        ])),
      )),
    );
    if (!mounted || result == null || result.isEmpty) return;
    setState(() {
      final picked = result.map((f) => _ToolInput(f.path, f.name, File(f.path).existsSync() ? File(f.path).lengthSync() : null)).toList();
      _toolInputs = _multiPick ? [..._toolInputs, ...picked] : picked;
      _syncToolInputs();
      statusMessage = '';
    });
    if (selectedTool == 'PDF Organize Et') await _openOrganizeEditor();
  }

  Future<void> _importFiles({String startLocation = 'default'}) async {
    if (isBusy || !_indexReady) return;
    setState(() => isBusy = true);
    try {
      final inputs = await _pickInputs('*/*', true, startLocation: startLocation);
      if (!mounted || inputs.isEmpty) return;
      final paths = await _channel.invokeListMethod<String>('archiveDocuments',
        {'paths': inputs.map((f) => f.path).toList(), 'names': inputs.map((f) => f.name).toList()});
      if (paths == null || paths.length != inputs.length) throw StateError('Dosyalar kaydedilemedi.');
      if (!mounted) return;
      setState(() {
        processedItems = [
          for (var i = 0; i < inputs.length; i++) ProcessedItem(
            path: paths[i], name: inputs[i].name, tool: 'İçe aktarıldı',
            mimeType: _mimeForPath(inputs[i].name), createdAt: DateTime.now()),
          ...processedItems,
        ];
        _configureFileSection('all');
      });
      await _persistFileIndex();
      _notify('${inputs.length} dosya eklendi.');
    } catch(e) { _notify('İçe aktarma hatası: $e'); }
    finally { if (mounted) setState(() => isBusy = false); }
  }

  Future<void> _openPdfReader(String path, String name) async {
    if (!mounted) return;
    await Navigator.push<void>(context, MaterialPageRoute(
      builder: (_) => _PdfReaderPage(path: path, name: name, channel: _channel,
        onShare: () => sharePaths([path]), onSave: () => savePaths([path]))));
  }

  void _viewItem(ProcessedItem item) {
    if (item.ext == 'PDF') {
      _openPdfReader(item.path, item.name);
    } else if (item.isImageScan || item.mimeType.startsWith('image/')) {
      Navigator.push<void>(context, MaterialPageRoute(builder: (_) =>
        _FullScreenPageViewer(path: item.path, pdfPath: item.path)));
    } else {
      openItem(item);
    }
  }

  Widget _extraField(String key, String label, {String initial = '', bool number = false, bool secret = false, int lines = 1}) {
    return Padding(padding: const EdgeInsets.only(bottom: 8), child: TextFormField(
      key: ValueKey('$selectedTool/$key/${secret ? _passwordRevision : 0}'),
      initialValue: _extraValues[key] ?? initial,
      onChanged: (v) => _extraValues[key] = v,
      enabled: !isBusy,
      obscureText: secret,
      maxLines: lines,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
    ));
  }

  Widget _buildExtraToolOptions() {
    final children = <Widget>[];
    Widget flag(String key,String label,bool initial) => SwitchListTile(
      contentPadding:EdgeInsets.zero,title:Text(label),value:(_v46Options[key] as bool?)??initial,
      onChanged:isBusy?null:(v)=>setState(()=>_v46Options[key]=v));
    Widget choices(String key,String label,List<String> items,List<dynamic> values,dynamic initial) =>
      Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(label),const SizedBox(height:6),
        Wrap(spacing:8,runSpacing:4,children:[
          for(int i=0;i<items.length;i++) ChoiceChip(label:Text(items[i]),
            selected:(_v46Options[key]??initial)==values[i],
            onSelected:isBusy?null:(_)=>setState(()=>_v46Options[key]=values[i])),
        ]),const SizedBox(height:12),
      ]);
    Widget quality() {
      final q=(_v46Options['quality'] as int?)??85;
      return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('Görsel kalitesi: %$q'),
        Slider(min:10,max:100,divisions:18,value:q.toDouble(),onChanged:isBusy?null:(v)=>setState(()=>_v46Options['quality']=v.round())),
        const Text('PNG kayıpsızdır; kalite ayarı JPEG ve WebP için geçerlidir.'),
      ]);
    }
    Widget range()=>_extraField('range','Sayfa / slayt aralığı (boş = tümü)',initial:'');
    switch(selectedTool){
      case 'Resim Sıkıştır':
        children.addAll([choices('format','Çıktı biçimi',['Aynı biçim','JPEG','PNG','WebP'],['ORIGINAL','JPG','PNG','WEBP'],'ORIGINAL'),
          quality(),choices('maxSide','En büyük kenar',['4096 px','2400 px','1600 px','1000 px'],[4096,2400,1600,1000],4096),
          const Text('Her görsel ayrı kaydedilir. Aynı formatta küçük dosya zaten daha verimliyse orijinali korunur; farklı format veya boyut seçilirse çıktı büyüyebilir.')]);
        break;
      case 'Resmi Boyutlandır':
        children.addAll([_extraField('width','Genişlik (px)',initial:'1200',number:true),
          _extraField('height','Yükseklik (px)',initial:'1600',number:true),
          flag('keepAspect','En-boy oranını koru',true),flag('allowUpscale','Küçük görselleri büyüt',false),
          choices('format','Çıktı biçimi',['Aynı biçim','JPEG','PNG','WebP'],['ORIGINAL','JPG','PNG','WEBP'],'ORIGINAL'),quality(),
          const Text('Çıktı en fazla 4096 px; oran korunursa seçilen alana sığdırılır.')]);
        break;
      case "JPG'e Dönüştür":
        children.addAll([quality(),const Text('Şeffaf alanlar beyaz olur. En büyük kenar 4096 px.')]);break;
      case "JPG'den Dönüştür":
        children.addAll([choices('format','Çıktı biçimi',['PNG','WebP'],['PNG','WEBP'],'PNG'),quality(),const Text('En büyük kenar 4096 px.')]);break;
      case 'PDF -> PowerPoint':
        children.addAll([range(),choices('editable','Dönüştürme türü',['Görünümü koru','Düzenlenebilir metin'],[false,true],false),
          choices('wide','Slayt oranı',['Standart 4:3','Geniş 16:9'],[false,true],false),
          if(_v46Options['editable']==true) ...[flag('ocr','Taranmış sayfalarda OCR (Latin)',true),
            const Text('Metin kutuları düzenlenebilir; özgün görseller ve düzen aktarılmaz.')]
          else ...[choices('maxSide','Görsel çözünürlüğü',['Standart','Yüksek','Çok yüksek'],[1400,2200,3000],2200),
            const Text('Her PDF sayfası bir görsel slayt olur; metin düzenlenemez.')]]);
        break;
      case 'PDF -> Excel':
        children.addAll([range(),choices('table','Hücre düzeni',['Konuma göre tablo','Her satır tek hücre'],[true,false],true),
          flag('singleSheet','Tüm sayfaları tek çalışma sayfasına al',false),
          flag('ocr','Taranmış sayfalarda OCR (Latin)',true),
          const Text('Tablo yapısı tahmini çıkarılır; hücre içeriği ve sayısal değerleri kontrol edin.')]);break;
      case 'PowerPoint -> PDF':
        children.addAll([range(),const Text('PPTX slaytlarının temel metin, renk ve görselleri PDF’ye aktarılır. Karmaşık grafikler, animasyonlar ve tema düzeni birebir korunmayabilir.')]);break;
      case 'Excel -> PDF':
        children.addAll([choices('landscape','A4 sayfa yönü',['Yatay','Dikey'],[true,false],true),
          choices('columns','Sayfa başına sütun',['4','6','8','10'],[4,6,8,10],6),
          choices('fontSize','Yazı boyutu',['8','10','12','14'],[8,10,12,14],10),
          const Text('XLSX verisi okunabilir tablolara çevrilir; özgün hücre biçimleri, grafikler ve formüllerin yeniden hesaplanması desteklenmez.')]);break;
    }
    return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:children)));
  }

  Future<void> _runExtraTool() async {
    final tool = selectedTool;
    if (tool == 'Metinden DOCX' ? createPdfBody.trim().isEmpty : cachedPath == null) {
      setState(() => statusMessage = tool == 'Metinden DOCX' ? 'Önce metin yazın.' : 'Önce dosya seçin.');
      return;
    }
    final args = <String, dynamic>{
      'tool':tool,'path':cachedPath ?? '', 'name':selectedName ?? 'Tospik',
      'uris':List<String>.of(selectedUris), 'title':createPdfTitle, 'body':createPdfBody,
      'format':tool=="JPG'den Dönüştür"?'PNG':'ORIGINAL','keepAspect':true,
      ..._v46Options,
      'inputs':_toolInputs.map((f)=>{'path':f.path,'name':f.name}).toList(),
    };
    for(final e in _extraValues.entries){
      if (['left','top','right','bottom','page','x','y','fontSize','width','height'].contains(e.key)){
        final n=int.tryParse(e.value);
        if(n==null){setState(()=>statusMessage='Sayısal alanları kontrol edin.');return;}
        args[e.key]=n;
      } else {args[e.key]=e.value;}
    }
    setState(() {isBusy=true;outputPaths=[];_operationSummary=null;});
    _startProgressSimulation(tool);
    try {
      final paths = await _channel.invokeListMethod<String>('runExtraTool',args);
      if(!mounted)return;
      if(paths==null||paths.isEmpty)throw PlatformException(code:'EMPTY_OUTPUT',message:'Çıktı dosyası oluşmadı.');
      await _registerOutputs(paths,tool);
      filesFilter=processedItems.first.ext;
      statusMessage='${paths.length} dosya hazır.';
      if(tool=='Resim Sıkıştır'){
        final before=_toolInputs.fold<int>(0,(n,f)=>n+(f.size??(File(f.path).existsSync()?File(f.path).lengthSync():0)));
        final after=outputPaths.fold<int>(0,(n,p)=>n+File(p).lengthSync());
        if(before>0)_operationSummary='Toplam: ${(before/1024).toStringAsFixed(0)} KB → ${(after/1024).toStringAsFixed(0)} KB • ${((before-after).abs()*100/before).toStringAsFixed(1)}% ${after>before?'artış':'tasarruf'}';
      }
      _finishProgress(success:true);
    } catch(e) {
      if(!mounted)return;
      _finishProgress(success:false);
      setState(()=>statusMessage=e is PlatformException ? 'İşlem hatası: ${e.message ?? e.code}' : 'İşlem hatası: $e');
    } finally {
      args.remove('password');
      if(mounted && _extraValues.containsKey('password')) setState((){_extraValues.remove('password');_passwordRevision++;});
    }
  }

  Future<void> _runV44() async {
    final operation = _v44Operation(selectedTool);
    if (operation == null || cachedPath == null) return;
    if (operation == 'sign' && (_v44Settings['placements'] as List?)?.isNotEmpty != true) {
      setState(() => statusMessage = 'En az bir sayfaya imza yerleştir.'); return;
    }
    if (operation == 'protect' && (_v44Settings['password'] != _v44Settings['confirmation'] ||
        (_v44Settings['password'] as String? ?? '').length < 8)) {
      setState(() => statusMessage = 'En az 8 karakterli parolayı iki kez aynı gir.'); return;
    }
    final args = <String, dynamic>{..._v44Settings,'operation': operation,
      'path': cachedPath!, 'name': selectedName ?? 'Tospik.pdf'};
    args.remove('confirmation');
    setState(() { isBusy = true; outputPaths = []; _operationSummary = null; });
    _startProgressSimulation(selectedTool);
    try {
      final path = await _channel.invokeMethod<String>('editPdfV44', args);
      if (path == null || path.isEmpty) throw StateError('PDF oluşturulamadı.');
      await _registerOutputs([path], selectedTool);
      if (!mounted) return;
      filesFilter = 'PDF';
      statusMessage = operation == 'repair' ? 'Okunabilen PDF verileri yeniden kaydedildi. Sonucu incele.' : 'PDF hazır. Kaynak dosya değişmedi.';
      _finishProgress(success: true);
    } catch(e) {
      if (!mounted) return;
      _finishProgress(success: false);
      setState(() => statusMessage = e is PlatformException ? 'İşlem hatası: ${e.message ?? e.code}' : 'İşlem hatası: $e');
    } finally {
      args.remove('password');
      if (mounted && (operation == 'protect' || operation == 'unlock')) {
        setState(() { _v44Settings.remove('password'); _v44Settings.remove('confirmation'); _passwordRevision++; });
      }
    }
  }

  Future<void> _runV45() async {
    final operation = _v45Operation(selectedTool);
    if (operation == null) return;
    if (operation == 'create' || operation == 'docx') {
      if (createPdfBody.trim().isEmpty && createPdfTitle.trim().isEmpty &&
          (operation == 'docx' || _toolInputs.isEmpty)) {
        setState(() => statusMessage = 'Metin, başlık veya fotoğraf ekle.'); return;
      }
    } else if (cachedPath == null) {
      setState(() => statusMessage = 'Önce PDF seç.');return;
    }
    final args = <String,dynamic>{
      ..._v45Settings,'operation':operation,'path':cachedPath ?? '',
      'name':selectedName ?? 'Tospik', 'title':createPdfTitle.trim(), 'body':createPdfBody,
      'images':_toolInputs.map((f)=>f.path).toList(),
      'script':operation=='ocr'?'latin':(_v45Settings['script'] ?? _v45Script(selectedOcrLangs)),
    };
    setState(() {isBusy=true;outputPaths=[];_operationSummary=null;});
    _startProgressSimulation(selectedTool);
    try {
      final result=await _channel.invokeMapMethod<String,dynamic>('documentV45',args);
      final path=result?['path'] as String?;
      if (path==null || path.isEmpty) throw StateError('Dosya oluşturulamadı.');
      await _registerOutputs([path],selectedTool);
      if(!mounted)return;
      filesFilter=operation=='txt'?'TXT':operation=='docx'?'DOCX':'PDF';
      if(operation=='ocr'||operation=='txt'||operation=='pdfa'&&_v45Settings['searchable']==true){
        _operationSummary='Mevcut metin: ${result?['nativePages']??0} sayfa • OCR: ${result?['ocrPages']??0} sayfa'
          '\nMetin bulunamayan: ${result?['emptyPages']??0} • Atlanan OCR satırı: ${result?['skippedLines']??0}';
      }
      if(operation=='pdfa')_operationSummary=('${_operationSummary??""}\nPDF/A-2b adayı: standart uygunluğu harici doğrulayıcı gerektirir.').trim();
      statusMessage=_operationSummary??'Belge hazır.';
      _finishProgress(success:true);
    }catch(e){
      if(!mounted)return;
      _finishProgress(success:false);
      setState(()=>statusMessage=e is PlatformException?'İşlem hatası: ${e.message??e.code}':'İşlem hatası: $e');
    }
  }

  Future<void> startFlow() async {
    if (isBusy) return;
    if (selectedTool == 'PDF Organize Et' && _organizeEntries == null) {
      await _openOrganizeEditor();
      return;
    }
    if (_v45Operation(selectedTool) != null) {
      await _runV45();
      return;
    }
    if (_v44Operation(selectedTool) != null) {
      await _runV44();
      return;
    }
    if (_extraToolIds.contains(selectedTool)) {
      await _runExtraTool();
      return;
    }
    if (selectedTool == 'PDF Ayır') {
      if ((_splitMode == 'extract' || _splitMode == 'remove') && _splitSelectedPages.isEmpty) {
        setState(() => statusMessage = 'Önce sayfaları seç.'); return;
      }
      if (_splitMode == 'ranges' && splitRange.trim().isEmpty) {
        setState(() => statusMessage = 'Sayfa aralığı gir.'); return;
      }
      if (_splitMode == 'fixed' && (int.tryParse(_splitChunk.trim()) ?? 0) <= 0) {
        setState(() => statusMessage = 'Parça başına geçerli bir sayfa sayısı gir.'); return;
      }
      if (_splitMode == 'size') {
        final mb = double.tryParse(_splitLimitMb.trim().replaceAll(',', '.'));
        if (mb == null || !mb.isFinite || mb <= 0 || mb > 1000000) {
          setState(() => statusMessage = 'Geçerli bir MB değeri gir.'); return;
        }
      }
    }
    if (selectedTool == 'PDF Oluştur') {
      final hasText = createPdfBody.trim().isNotEmpty;
      final hasImages = selectedUris.isNotEmpty;
      if (!hasText && !hasImages) {
        setState(() => statusMessage = 'Metin yaz veya en az 1 görsel seç.');
        return;
      }
    } else {
      if (selectedUris.isEmpty) {
        setState(() => statusMessage = 'Önce "Dosya Seç" ile bir dosya seç.');
        return;
      }
      if (selectedTool == 'PDF Birleştir' && selectedUris.length < 2) {
        setState(() => statusMessage = 'Birleştirmek için en az 2 PDF seç.');
        return;
      }
      final needsCache = selectedTool == 'PDF -> JPG' ||
          selectedTool == 'PDF -> Word' ||
          selectedTool == 'Word -> PDF' ||
          selectedTool == 'PDF Döndür' || selectedTool == "PDF'yi Kırp" ||
          selectedTool == 'PDF Ayır' ||
          selectedTool == 'PDF Sıkıştır' ||
          selectedTool == 'PDF Organize Et' ||
          selectedTool == 'Sayfa Numaraları' ||
          selectedTool == 'Filigran' ||
          selectedTool == 'PDF İmzala' ||
          selectedTool == 'OCR PDF' ||
          selectedTool == 'TXT Dışa Aktar';

      if (needsCache && cachedPath == null) {
        setState(() => statusMessage = 'Önbellek dosyası bulunamadı, tekrar seç.');
        return;
      }
    }

    setState(() { isBusy = true; outputPaths = []; _operationSummary = null; });
    _startProgressSimulation(selectedTool);

    try {
      if (selectedTool == 'JPG -> PDF') {
        final outPath =
            await _channel.invokeMethod<String>('imagesToPdf', {'uris': selectedUris});
        await _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'PDF oluşturuldu:\n$outPath';
      } else if (selectedTool == 'PDF -> JPG') {
        final paths =
            await _channel.invokeListMethod<String>('pdfToJpg', {'cachedPath': cachedPath});
        await _registerOutputs(paths ?? const <String>[], selectedTool);
        filesFilter = 'JPG';
        statusMessage = '${outputPaths.length} sayfa JPG üretildi.';
      } else if (selectedTool == 'PDF Birleştir') {
        final outPath =
            await _channel.invokeMethod<String>('mergePdfs', {'uris': selectedUris});
        await _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'Birleşik PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF Ayır') {
        final mb = double.tryParse(_splitLimitMb.trim().replaceAll(',', '.'));
        final cap = _splitMode == 'size' && mb != null ? (mb * 1024 * 1024).round() : 0;
        final paths = await _channel.invokeListMethod<String>('splitPdf', {
          'cachedPath': cachedPath, 'sourceName': selectedName,
          'mode': _splitMode, 'range': splitRange.trim(),
          'chunk': int.tryParse(_splitChunk.trim()) ?? 1,
          'combine': _combineSplit, 'selected': _splitSelectedPages, 'capBytes': cap,
        });
        await _registerOutputs(paths ?? const <String>[], selectedTool);
        filesFilter = 'PDF';
        _operationSummary = '${outputPaths.length} PDF hazır. Kaynak belge değiştirilmedi.';
        statusMessage = _operationSummary!;
      } else if (selectedTool == 'PDF Sıkıştır') {
        final paths = <String>[];
        var oldTotal = 0;
        var newTotal = 0;
        final inputs = List<_ToolInput>.of(_toolInputs);
        for (var i = 0; i < inputs.length; i++) {
          final input = inputs[i];
          if (mounted) setState(() => processingStage = '${i + 1}/${inputs.length} • ${input.name}');
          final res = await _channel.invokeMapMethod<String, dynamic>('compressPdf', {
            'cachedPath': input.path, 'sourceName': input.name, 'level': compressLevel,
          });
          final outPath = res?['path'] as String?;
          if (outPath == null || outPath.isEmpty) throw StateError('Sıkıştırma çıktısı oluşmadı.');
          paths.add(outPath);
          oldTotal += (res?['origBytes'] as num?)?.toInt() ?? 0;
          newTotal += (res?['newBytes'] as num?)?.toInt() ?? 0;
        }
        await _registerOutputs(paths, selectedTool);
        filesFilter = 'PDF';
        final saved = oldTotal > 0 ? ((oldTotal - newTotal) / oldTotal * 100).clamp(0, 100).toStringAsFixed(1) : '0';
        _operationSummary = '${_formatSize(oldTotal)} → ${_formatSize(newTotal)} (%$saved küçülme)'
          '${oldTotal == newTotal ? '\nDaha küçük güvenli bir çıktı üretilemedi; kaynak kalite korundu.' : ''}';
        statusMessage = _operationSummary!;
      } else if (selectedTool == 'PDF Organize Et') {
        final entries = _organizeEntries!;
        final outPath = await _channel.invokeMethod<String>('organizePdf', {
          'sourceName': selectedName, 'entries': entries.map((e) => e.toMap()).toList(),
        });
        await _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        _operationSummary = '${entries.length} sayfa tek PDF olarak düzenlendi.';
        statusMessage = _operationSummary!;
      } else if (_v43Operation(selectedTool) != null) {
        final outPath = await _channel.invokeMethod<String>('decoratePdf', {
          ..._v43Settings, 'operation': _v43Operation(selectedTool), 'path': cachedPath,
          'name': selectedName ?? 'Tospik.pdf',
        });
        if (outPath == null || outPath.isEmpty) throw StateError('PDF oluşturulamadı.');
        await _registerOutputs([outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'PDF hazır. Orijinal dosya korunmuştur.';
      } else if (selectedTool == 'PDF -> Word') {
        final outPath = await _channel.invokeMethod<String>('pdfToDocx', {
          'cachedPath': cachedPath,
          'sourceName': selectedName ?? 'belge.pdf',
        });
        await _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'DOCX';
        statusMessage = 'DOCX hazır:\n$outPath';
      } else if (selectedTool == 'Word -> PDF') {
        final outPath = await _channel.invokeMethod<String>('docxToPdf', {
          'cachedPath': cachedPath,
          'sourceName': selectedName ?? 'belge.docx',
        });
        await _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'PDF hazır:\n$outPath';
      } else if (selectedTool == 'Resim Sıkıştır') {
        final paths = await _channel.invokeListMethod<String>('compressImages', {
          'uris': selectedUris,
          'quality': imageQuality,
        });
        await _registerOutputs(paths ?? const <String>[], selectedTool);
        filesFilter = 'JPG';
        statusMessage = '${outputPaths.length} görsel sıkıştırıldı (%$imageQuality).';
      }
      _finishProgress(success: outputPaths.isNotEmpty);
    } on PlatformException catch (e) {
      if (!mounted) return;
      _finishProgress(success: false);
      setState(() => statusMessage = '$selectedTool hatası: ${e.message ?? e.code}');
    } catch (e) {
      if (!mounted) return;
      _finishProgress(success: false);
      setState(() => statusMessage = 'Beklenmeyen hata: $e');
    }
  }

  Future<void> savePaths(List<String> paths) async {
    if (isBusy || paths.isEmpty) return;
    setState(() => isBusy = true);
    try {
      var savedCount = 0;
      for (final path in paths) {
        final saved = await _channel.invokeMethod<bool>('saveFile', {
          'sourcePath': path,
          'fileName': _itemForPath(path)?.name ?? _fileNameFromPath(path),
          'mimeType': _mimeForPath(path),
        });
        if (saved == true) savedCount += 1;
      }
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage =
            savedCount == 0 ? 'İndirme iptal edildi.' : '$savedCount dosya indirildi.';
      });
      _notify(statusMessage);
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = 'İndirme hatası: ${e.message ?? e.code}';
      });
      _notify(statusMessage);
    }
  }

  Future<void> sharePaths(List<String> paths) async {
    if (isBusy || paths.isEmpty) return;
    setState(() => isBusy = true);
    try {
      if (paths.length == 1) {
        final path = paths.first;
        await _channel.invokeMethod<void>('shareFile', {
          'sourcePath': path,
          'mimeType': _mimeForPath(path),
        });
      } else {
        await _channel.invokeMethod<void>('shareFiles', {
          'sourcePaths': paths,
          'mimeType': _mimeForPaths(paths),
        });
      }
      if (!mounted) return;
      setState(() => isBusy = false);
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = 'Paylaşma hatası: ${e.message ?? e.code}';
      });
    }
  }

  Future<void> clearCache() async {
    if (isBusy) return;
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Geçici dosyaları temizle?'),
      content: const Text('Kaydedilmiş belgeler korunur. Kaydedilmemiş taramalar ve seçili geçici dosyalar silinir.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Temizle'))],
    ));
    if (confirmed != true || !mounted) return;
    setState(() => isBusy = true);
    try {
      final deleted = await _channel
          .invokeMethod<int>('clearCache')
          .timeout(const Duration(seconds: 5));
      if (!mounted) return;
      setState(() {
        selectedUris = [];
        scanPages = [];
        _undoStacks.clear();
        _cornerUndoStacks.clear();
        activeScanIndex = 0;
        selectedName = null;
        selectedSize = null;
        cachedPath = null;
        _v44Settings.clear();
        lastOcrText = null;
        outputPaths = [];
        _toolInputs = [];
        _toolSession = false;
        showCompleted = false;
        isBusy = false;
        statusMessage = 'Önbellek temizlendi (${deleted ?? 0} öğe).';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Önbellek temizlendi (${deleted ?? 0} öğe).')),
        );
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = 'Önbellek temizlenemedi: ${e.message ?? e.code}';
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = 'Önbellek yanıt vermedi.';
      });
    }
  }

  void _openAppLanguageSheet() {
    var tempLang = selectedAppLang;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.74,
            child: Column(
              children: [
                ListTile(
                  title: Text(_tr('app_lang'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('OCR dilleriyle aynı dil listesi'),
                  trailing: TextButton(
                    onPressed: () async {
                      setState(() => selectedAppLang = tempLang);
                      await _saveSettingsPrefs();
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Kaydet'),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    itemCount: _ocrLanguages.length,
                    itemBuilder: (_, i) {
                      final item = _ocrLanguages[i];
                      final checked = tempLang == item.code;
                      return RadioListTile<String>(
                        activeColor: const Color(0xFFE53935),
                        title: Text(item.name),
                        value: item.code,
                        groupValue: tempLang,
                        onChanged: (v) {
                          if (v != null) setModalState(() => tempLang = v);
                        },
                        secondary: checked ? const Icon(Icons.check, color: Color(0xFFE53935)) : null,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openOcrLanguageSheet() {
    showModalBottomSheet<void>(context:context,showDragHandle:true,builder:(ctx)=>SafeArea(
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        const ListTile(title:Text('TXT OCR varsayılan modeli',style:TextStyle(fontWeight:FontWeight.bold)),
          subtitle:Text('Modeller APK ile gelir. Aranabilir OCR PDF şu anda Latin alfabesini destekler.')),
        for(final entry in _v45Scripts.entries)
          ListTile(title:Text(entry.value),trailing:_v45Script(selectedOcrLangs)==entry.key?const Icon(Icons.check_circle):null,
            onTap:()async{
              setState(()=>selectedOcrLangs={entry.key});
              await _saveSettingsPrefs();
              if(ctx.mounted)Navigator.pop(ctx);
            }),
      ]),
    ));
  }

  void _openLegalModal({required String title, required String content}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.82,
          child: Column(
            children: [
              ListTile(
                title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                trailing: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
              ),
              const Divider(height: 1),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                  child: SelectableText(content, style: const TextStyle(height: 1.5, fontSize: 13.5)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProcessingView() {
    final pct = (progress * 100).round();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 148,
              height: 148,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 148,
                    height: 148,
                    child: CircularProgressIndicator(
                      value: _toolSession ? null : progress,
                      strokeWidth: 10,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF34C759)),
                    ),
                  ),
                  Text(_toolSession ? '' : '$pct%', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const Text('İşleniyor...', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(processingStage, style: TextStyle(fontSize: 14, color: Colors.grey.shade600), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedView() {
    final count = outputPaths.length;
    final firstName = count > 0 ? _fileNameFromPath(outputPaths.first) : 'dosya';
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _confettiController,
              builder: (context, _) => CustomPaint(
                painter: _ConfettiPainter(progress: _confettiController.value, particles: _particles),
              ),
            ),
          ),
        ),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFF34C759), width: 7)),
                  child: const Icon(Icons.check_rounded, size: 64, color: Color(0xFF34C759)),
                ),
                const SizedBox(height: 24),
                const Text('İşlem tamamlandı', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(count > 1 ? '$count dosya hazır' : firstName, style: TextStyle(fontSize: 14, color: Colors.grey.shade600), textAlign: TextAlign.center),
                if (_operationSummary != null) Padding(padding: const EdgeInsets.only(top: 10),
                  child: Text(_operationSummary!, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600))),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE53935), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                    onPressed: () => setState(() {
                      showCompleted = false;
                      _configureFileSection('processed', keepFilter: true);
                    }),
                    child: const Text('Dosyalara git', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 12),
                if (count == 1)
                  OutlinedButton.icon(onPressed: isBusy ? null : () {
                    final item = _itemForPath(outputPaths.first);
                    if (item != null) _viewItem(item);
                  }, icon: const Icon(Icons.visibility_outlined), label: const Text('Sonucu aç')),
                Row(
                  children: [
                    Expanded(child: OutlinedButton.icon(onPressed: isBusy ? null : () => savePaths(outputPaths), icon: const Icon(Icons.download), label: const Text('İndir'))),
                    const SizedBox(width: 12),
                    Expanded(child: OutlinedButton.icon(onPressed: isBusy ? null : () => sharePaths(outputPaths), icon: const Icon(Icons.share), label: const Text('Paylaş'))),
                  ],
                ),
                const SizedBox(height: 8),
                TextButton(onPressed: () => setState(() => showCompleted = false), child: const Text('Yeni işlem yap')),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _toolTile(ToolSpec t) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: isBusy ? null : () => _activateTool(t.id),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 9),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 38, height: 38,
              decoration: BoxDecoration(color: t.color.withValues(alpha: .13), borderRadius: BorderRadius.circular(12)),
              child: Icon(t.icon, color: t.color)),
            const Spacer(),
            IconButton(
              visualDensity: VisualDensity.compact, padding: EdgeInsets.zero,
              tooltip: _favoriteTools.contains(t.id) ? 'Kısayoldan kaldır' : 'Kısayola ekle',
              onPressed: isBusy ? null : () {
                setState(() {
                  if (!_favoriteTools.remove(t.id)) _favoriteTools.add(t.id);
                });
                _persistFileIndex();
              },
              icon: Icon(_favoriteTools.contains(t.id) ? Icons.star_rounded : Icons.star_border_rounded,
                size: 20, color: _favoriteTools.contains(t.id) ? Colors.amber.shade700 : null),
            ),
          ]),
          const Spacer(),
          Text(t.label, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        ]),
      ),
    ),
  );

  Widget _buildHomeTab() {
    final recent = processedItems.take(5).toList();
    final favorites = tools.where((t) => _favoriteTools.contains(t.id)).toList();
    final colors = Theme.of(context).colorScheme;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Belgelerini yönet', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, color: colors.onPrimaryContainer)),
          const SizedBox(height: 8),
          Text('${processedItems.length} kayıtlı belge', style: TextStyle(color: colors.onPrimaryContainer)),
          const SizedBox(height: 18),
          Wrap(spacing: 10, runSpacing: 8, children: [
            FilledButton.icon(onPressed: isBusy ? null : openLiveCameraScanner, icon: const Icon(Icons.document_scanner_outlined), label: const Text('Belge tara')),
            OutlinedButton.icon(onPressed: isBusy ? null : _importFiles, icon: const Icon(Icons.file_upload_outlined), label: const Text('Dosya ekle')),
          ]),
        ]),
      ),
      const SizedBox(height: 22),
      Row(children: [
        const Expanded(child: Text('Kısayollar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
        TextButton(onPressed: () => setState(() => currentTab = 2), child: const Text('Tüm araçlar')),
      ]),
      if (favorites.isEmpty) const Text('Araçlardaki yıldız ile kısayol ekleyebilirsin.')
      else GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        itemCount: favorites.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, mainAxisSpacing: 8, crossAxisSpacing: 8, mainAxisExtent: 105),
        itemBuilder: (_, i) => _toolTile(favorites[i])),
      const SizedBox(height: 18),
      Row(children: [
        const Expanded(child: Text('Son belgeler', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
        TextButton(onPressed: () => _openFileSection('all'), child: const Text('Tümünü gör')),
      ]),
      if (recent.isEmpty)
        const Card(child: Padding(padding: EdgeInsets.all(20), child: Text('Henüz kayıtlı belge yok. Bir dosya ekleyebilir veya belge tarayabilirsin.')))
      else for (final item in recent) _fileRow(item, selectable: false),
    ]);
  }

  Widget _buildScannerTab() {
    final imageScans = processedItems.where((e) => e.isImageScan).toList(growable: false);
    final pdfItems = processedItems.where((e) => !e.isImageScan && e.ext == 'PDF').toList(growable: false);
    final list = scannerSubTab == 0 ? imageScans : pdfItems;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: _ScannerTopCard(
                  title: 'Taranan Görseller',
                  count: imageScans.length,
                  icon: Icons.photo_library_rounded,
                  iconColor: const Color(0xFF43A047),
                  selected: scannerSubTab == 0,
                  onTap: () => setState(() => scannerSubTab = 0),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ScannerTopCard(
                  title: 'Dönüştürülen PDF\'ler',
                  count: pdfItems.length,
                  icon: Icons.description_rounded,
                  iconColor: const Color(0xFF1E88E5),
                  selected: scannerSubTab == 1,
                  onTap: () => setState(() => scannerSubTab = 1),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.document_scanner_outlined, size: 64, color: Colors.grey.shade400),
                      const SizedBox(height: 12),
                      const Text('Dosya bulunamadı', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE53935)),
                        onPressed: openLiveCameraScanner,
                        icon: const Icon(Icons.photo_camera),
                        label: const Text('Kamera ile Tara'),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final item = list[i];
                    final thumb = item.pagePreviewPaths.isNotEmpty
                        ? item.pagePreviewPaths.first
                        : (item.isImageScan ? item.path : null);
                    return ListTile(
                      onTap: () => item.isImageScan
                          ? Navigator.push(context, MaterialPageRoute(builder: (_) => _FullScreenPageViewer(path: thumb, pdfPath: item.path)))
                          : item.tool == 'Belge Tara' ? _openScanDocumentDetail(item) : _openPdfReader(item.path, item.name),
                      leading: Container(
                        width: 48,
                        height: 60,
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: Colors.grey.shade300)),
                        clipBehavior: Clip.antiAlias,
                        child: thumb != null
                            ? Image.file(File(thumb), fit: BoxFit.cover, cacheWidth: 400)
                            : const Icon(Icons.picture_as_pdf, color: Color(0xFFE53935)),
                      ),
                      title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text('1 Bileşen'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'open') openItem(item);
                          if (v == 'save') savePaths([item.path]);
                          if (v == 'share') sharePaths([item.path]);
                          if (v == 'delete') _moveToTrash([item]);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'open', child: Text('Aç')),
                          PopupMenuItem(value: 'save', child: Text('Kaydet')),
                          PopupMenuItem(value: 'share', child: Text('Paylaş')),
                          PopupMenuItem(value: 'delete', child: Text('Sil')),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildAccountCard() {
    final providerIcon = switch (authProvider) {
      'google' => Icons.g_mobiledata_rounded,
      'facebook' => Icons.facebook,
      'sso' => Icons.vpn_key_outlined,
      _ => Icons.verified_user_rounded,
    };
    final providerColor = switch (authProvider) {
      'google' => const Color(0xFF4285F4),
      'facebook' => const Color(0xFF1877F2),
      'sso' => const Color(0xFF283593),
      _ => const Color(0xFF2E7D32),
    };

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: isSignedIn
          ? ListTile(
              onTap: _openLoginPage,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: const Color(0xFFE53935).withValues(alpha: 0.14),
                    child: const Icon(Icons.person, color: Color(0xFFE53935)),
                  ),
                  Positioned(
                    right: -3,
                    bottom: -3,
                    child: CircleAvatar(
                      radius: 11,
                      backgroundColor: Colors.white,
                      child: Icon(providerIcon, size: 17, color: providerColor),
                    ),
                  ),
                ],
              ),
              title: Row(
                children: [
                  Flexible(child: Text(profileName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold))),
                  const SizedBox(width: 6),
                  Icon(Icons.verified, size: 16, color: providerColor),
                ],
              ),
              subtitle: Text(profileEmail),
              trailing: IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: const Color(0xFFE53935)),
                icon: const Icon(Icons.edit, color: Colors.white, size: 18),
                onPressed: _openLoginPage,
              ),
            )
          : ListTile(
              onTap: _openLoginPage,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: Colors.grey.shade200,
                child: const Icon(Icons.person, color: Colors.grey, size: 28),
              ),
              title: Text(_tr('sign_in_or_up'), style: const TextStyle(color: Color(0xFFE53935), fontWeight: FontWeight.w600, fontSize: 16)),
            ),
    );
  }

  Widget _buildSettingsTab() {
    final activeAppLangName = _ocrLanguages.firstWhere((l) => l.code == selectedAppLang, orElse: () => (code: 'tr', name: 'Türkçe')).name;
    final activeOcrNames = _v45Scripts[_v45Script(selectedOcrLangs)] ?? 'Latin';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
      children: [
        _buildAccountCard(),
        const SizedBox(height: 16),
        _SettingsSectionTitle(_tr('account')),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              const ListTile(
                leading: Icon(Icons.check_circle_outline),
                title: Text('Ücretsiz kullanım'),
                subtitle: Text('Tüm mevcut araçlar ücretsiz.'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SettingsSectionTitle(_tr('preferences')),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              SwitchListTile(secondary: const Icon(Icons.data_saver_on_outlined), title: Text(_tr('mobile_data')), activeThumbColor: const Color(0xFFE53935), value: askBeforeMobileData, onChanged: (v) async { setState(() => askBeforeMobileData = v); await _saveSettingsPrefs(); }),
              const Divider(height: 1),
              SwitchListTile(secondary: const Icon(Icons.dark_mode_outlined), title: Text(_tr('dark_mode')), activeThumbColor: const Color(0xFFE53935), value: widget.isDarkMode, onChanged: (v) async { widget.onDarkModeChanged(v); await _saveSettingsPrefs(); }),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.language_outlined), title: Text(_tr('app_lang')), subtitle: Text(activeAppLangName), trailing: const Icon(Icons.chevron_right), onTap: _openAppLanguageSheet),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.document_scanner_outlined), title: const Text('TXT OCR varsayılan modeli'), subtitle: Text(activeOcrNames.isEmpty ? 'Seçilmedi' : activeOcrNames), trailing: const Icon(Icons.chevron_right), onTap: _openOcrLanguageSheet),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.cleaning_services_outlined), title: Text(_tr('clear_cache')), subtitle: Text(_tr('clear_cache_sub')), onTap: isBusy ? null : clearCache),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SettingsSectionTitle(_tr('more')),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              ListTile(leading: const Icon(Icons.description_outlined), title: Text(_tr('terms')), trailing: const Icon(Icons.chevron_right), onTap: () => _openLegalModal(title: _tr('terms'), content: _tospikTermsText)),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.lock_outline), title: Text(_tr('privacy')), trailing: const Icon(Icons.chevron_right), onTap: () => _openLegalModal(title: _tr('privacy'), content: _tospikPrivacyText)),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.favorite_border), title: Text(_tr('about')), trailing: const Icon(Icons.chevron_right), onTap: () => _openLegalModal(title: _tr('about'), content: 'Tospik Tarayıcı & PDF, belge tarama, kenar düzeltme, OCR ve PDF araçlarını tek uygulamada sunan bağımsız bir projedir.')),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.info_outline), title: Text(_tr('support')), trailing: const Icon(Icons.chevron_right), onTap: _openSupportPage),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.share_outlined), title: Text(_tr('share_app')), trailing: const Icon(Icons.chevron_right), onTap: _shareApp),
            ],
          ),
        ),
        if (isSignedIn) ...[
          const SizedBox(height: 18),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: ListTile(leading: const Icon(Icons.logout_rounded, color: Color(0xFFE53935)), title: Text(_tr('logout'), style: const TextStyle(color: Color(0xFFE53935), fontWeight: FontWeight.w600, fontSize: 16)), onTap: _signOut),
          ),
        ],
        const SizedBox(height: 24),
        const Center(
          child: Column(
            children: [
              Text('TOSPIK PDF', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2)),
              SizedBox(height: 4),
              Text('Sürüm 1.1.1 • Revizyon 2026-12-25', style: TextStyle(color: Colors.grey, fontSize: 12)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildToolsTab() {
    final categories = ['Tümü', 'PDF', 'Dönüştür', 'Görsel'];
    final visible = tools.where((t) =>
      (toolCategory == 'Tümü' || t.category == toolCategory) &&
      t.label.toLowerCase().contains(searchQuery.trim().toLowerCase())).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      TextFormField(initialValue: searchQuery, decoration: InputDecoration(
        hintText: 'Araç ara', prefixIcon: const Icon(Icons.search),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16))),
        onChanged: (v) => setState(() => searchQuery = v)),
      const SizedBox(height: 10),
      Wrap(spacing: 7, children: categories.map((c) => ChoiceChip(label: Text(c),
        selected: toolCategory == c, onSelected: (_) => setState(() => toolCategory = c))).toList()),
      const SizedBox(height: 12),
      if (visible.isEmpty) const Center(child: Text('Araç bulunamadı.')),
      GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        itemCount: visible.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, mainAxisSpacing: 9, crossAxisSpacing: 9, mainAxisExtent: 105),
        itemBuilder: (_, i) => _toolTile(visible[i])),
    ]);
  }

  Widget _pageCountLabel() => FutureBuilder<int?>(
    future: _pageToolCount,
    builder: (_, snap) {
      if (cachedPath == null) return const Text('Bir PDF seç.');
      if (snap.connectionState != ConnectionState.done) return const Text('Sayfa sayısı okunuyor…');
      return Text(snap.data == null ? 'Sayfa sayısı okunamadı.' : '${snap.data} sayfa',
        style: const TextStyle(fontWeight: FontWeight.w600));
    },
  );

  Widget _buildSplitOptions() {
    const modes = <(String, String)>[
      ('ranges', 'Aralıklar'), ('fixed', 'Sabit sayfa'), ('all', 'Tüm sayfalar'),
      ('extract', 'Sayfa çıkar'), ('remove', 'Sayfa sil'), ('size', 'Boyuta göre'),
    ];
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('Ayırma yöntemi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
          _pageCountLabel(),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 7, runSpacing: 4, children: [
          for (final mode in modes) ChoiceChip(label: Text(mode.$2), selected: _splitMode == mode.$1,
            onSelected: isBusy ? null : (_) => setState(() {
              _splitMode = mode.$1; _combineSplit = mode.$1 == 'extract'; statusMessage = '';
            })),
        ]),
        const SizedBox(height: 14),
        if (_splitMode == 'ranges') ...[
          TextField(controller: _splitController, enabled: !isBusy,
            keyboardType: TextInputType.text,
            decoration: const InputDecoration(labelText: 'Sayfa aralıkları', hintText: '1-3,5,7-9',
              helperText: 'Virgülle ayır; ör. 1-3,5-7.', border: OutlineInputBorder()),
            onChanged: (v) => splitRange = v),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Aralıkları tek PDF yap'),
            value: _combineSplit, onChanged: isBusy ? null : (v) => setState(() => _combineSplit = v)),
        ],
        if (_splitMode == 'fixed') TextFormField(key: const ValueKey('split-chunk'), initialValue: _splitChunk,
          enabled: !isBusy, keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Her dosyada kaç sayfa?', border: OutlineInputBorder()),
          onChanged: (v) => _splitChunk = v),
        if (_splitMode == 'all') const Text('Her sayfa ayrı bir PDF dosyası olur.'),
        if (_splitMode == 'extract' || _splitMode == 'remove') ...[
          OutlinedButton.icon(onPressed: isBusy || cachedPath == null ? null : _selectSplitPages,
            icon: const Icon(Icons.grid_view), label: Text('${_splitSelectedPages.length} sayfa seçili — sayfaları seç')),
          Text(_splitMode == 'remove' ? 'Seçilen sayfalar yeni PDF’ye alınmaz. Orijinal dosya korunur.' : 'Yalnızca seçtiğin sayfalar dışa aktarılır.'),
          if (_splitMode == 'extract') SwitchListTile(contentPadding: EdgeInsets.zero,
            title: const Text('Seçili sayfaları tek PDF yap'), value: _combineSplit,
            onChanged: isBusy ? null : (v) => setState(() => _combineSplit = v)),
        ],
        if (_splitMode == 'size') ...[
          TextFormField(key: const ValueKey('split-size'), initialValue: _splitLimitMb, enabled: !isBusy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'En fazla boyut (MB)', border: OutlineInputBorder()),
            onChanged: (v) => _splitLimitMb = v),
          const SizedBox(height: 7),
          const Text('Her parçanın gerçek dosya boyutu ölçülür. Tek bir sayfa hedefi aşarsa hedefi büyütmen veya PDF’yi önce sıkıştırman gerekir.'),
        ],
      ],
    )));
  }

  Widget _buildCompressionOptions() {
    const levels = <(String, String, String)>[
      ('low', 'Hafif', 'Kalite öncelikli'),
      ('medium', 'Dengeli', 'Kalite ve boyut dengesi'),
      ('high', 'Güçlü', 'Daha küçük dosya'),
    ];
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Sıkıştırma seviyesi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        for (final item in levels) Padding(padding: const EdgeInsets.only(top: 8),
          child: InkWell(borderRadius: BorderRadius.circular(12),
            onTap: isBusy ? null : () => setState(() => compressLevel = item.$1),
            child: Container(padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
                color: compressLevel == item.$1 ? Theme.of(context).colorScheme.primaryContainer : null,
                border: Border.all(color: compressLevel == item.$1 ? Theme.of(context).colorScheme.primary : Theme.of(context).dividerColor)),
              child: Row(children: [
                Icon(compressLevel == item.$1 ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.$2, style: const TextStyle(fontWeight: FontWeight.bold)), Text(item.$3),
                ])),
              ]),
            ),
          )),
        const SizedBox(height: 10),
        const Text('Metin ve vektörler görüntüye çevrilmez. Uygun fotoğraflar sıkıştırılır; zaten küçük olan PDF büyütülmez.'),
      ],
    )));
  }

  Widget _buildOrganizeOptions() => Card(child: Padding(padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Sayfa düzeni', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      if (_organizeEntries != null) Text('${_organizeEntries!.length} sayfa yeni belgeye alınacak.') else _pageCountLabel(),
      const SizedBox(height: 8),
      OutlinedButton.icon(onPressed: isBusy || cachedPath == null ? null : _openOrganizeEditor,
        icon: const Icon(Icons.view_agenda_outlined), label: const Text('Sayfaları düzenle')),
      const Text('Sırala, döndür, çoğalt, sil veya başka bir PDF’den sayfa ekle.'),
    ]),
  ));

  Widget _buildToolSession() {
    final create = selectedTool == 'PDF Oluştur' || selectedTool == 'Metinden DOCX';
    final canRun = !isBusy && (selectedTool == 'PDF Birleştir' ? _toolInputs.length >= 2 :
      create ? (createPdfTitle.trim().isNotEmpty || createPdfBody.trim().isNotEmpty || (selectedTool == 'PDF Oluştur' && _toolInputs.isNotEmpty)) :
      _toolInputs.isNotEmpty);
    return Column(children: [
      Expanded(child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (selectedTool != 'Metinden DOCX') ...[
            Row(children: [
              Expanded(child: Text('${_toolInputs.length} seçili dosya', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
              if (selectedTool == 'PDF Birleştir') TextButton.icon(
                onPressed: isBusy ? null : () => pickFileNative(append: true), icon: const Icon(Icons.add), label: const Text('PDF ekle')),
            ]),
            if (selectedTool == 'PDF Birleştir')
              const Padding(padding: EdgeInsets.only(bottom: 9), child: Text('Sürükleyerek sırala. Dosyalar bu sırayla birleştirilir.')),
            if (_toolInputs.isEmpty && !isBusy)
              const Padding(padding: EdgeInsets.all(8), child: Text('Henüz dosya seçilmedi.')),
            ReorderableListView.builder(
              shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: _toolInputs.length,
              onReorder: (oldIndex, newIndex) {
                if (isBusy || !_multiPick) return;
                setState(() {
                  if (newIndex > oldIndex) newIndex--;
                  final item = _toolInputs.removeAt(oldIndex);
                  _toolInputs.insert(newIndex, item);
                  _syncToolInputs();
                });
              },
              itemBuilder: (context, index) {
                final input = _toolInputs[index];
                final isPdf = input.name.toLowerCase().endsWith('.pdf');
                return Card(
                  key: ObjectKey(input),
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${index + 1}')),
                    title: Text(input.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text(_formatSize(input.size)),
                    onTap: isPdf && !isBusy ? () => _openPdfReader(input.path, input.name) : null,
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(tooltip: 'Çıkar', onPressed: isBusy ? null : () => setState(() {
                        _toolInputs.removeAt(index); _syncToolInputs();
                      }), icon: const Icon(Icons.close)),
                      if (_multiPick && !isBusy)
                        ReorderableDragStartListener(index: index, child: const Padding(
                          padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle))),
                    ]),
                  ),
                );
              },
            ),
            if (selectedTool != 'PDF Birleştir' || _toolInputs.isEmpty)
              OutlinedButton.icon(onPressed: isBusy ? null : () => pickFileNative(append: _multiPick && _toolInputs.isNotEmpty),
                icon: const Icon(Icons.folder_open), label: Text(_toolInputs.isEmpty ? 'Dosya seç' : _multiPick ? 'Dosya ekle' : 'Dosyayı değiştir')),
            OutlinedButton.icon(onPressed: isBusy ? null : _pickSavedFiles,
              icon: const Icon(Icons.folder_copy_outlined), label: const Text('Tospik belgelerinden seç')),
            if (isBusy) const LinearProgressIndicator(),
          ],
        if (selectedTool == 'PDF -> Word')
          const Card(child: Padding(padding: EdgeInsets.all(12),
            child: Text('Tüm sayfalar tek Word dosyasına aktarılır. Büyük belgeler daha uzun sürebilir ve yeterli boş alan gerektirir.'))),
        if (selectedTool == 'PDF Sıkıştır') _buildCompressionOptions(),
        if (selectedTool == 'PDF Organize Et') _buildOrganizeOptions(),
        if (_v44Operation(selectedTool) != null && cachedPath != null)
          _PdfV44Options(key: ValueKey('$selectedTool/$cachedPath/$_passwordRevision'),
            channel: _channel, path: cachedPath!, name: selectedName ?? 'Tospik.pdf',
            operation: _v44Operation(selectedTool)!, values: _v44Settings, busy: isBusy,
            onBusy: (v) { if (mounted) setState(() => isBusy = v); }),
        if (selectedTool == 'PDF Oluştur' || selectedTool == 'Metinden DOCX') ...[
          Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(children:[
            TextField(controller:_createTitleController,enabled:!isBusy,decoration:const InputDecoration(labelText:'Belge başlığı (isteğe bağlı)',border:OutlineInputBorder()),onChanged:(v)=>setState(()=>createPdfTitle=v)),
            const SizedBox(height:10),
            TextField(controller:_createBodyController,enabled:!isBusy,minLines:5,maxLines:14,
              decoration:const InputDecoration(labelText:'Belge metni',border:OutlineInputBorder()),
              onChanged:(v)=>setState(()=>createPdfBody=v)),
          ]))),
        ],
        if (_v45Operation(selectedTool) != null)
          _DocumentV45Options(key:ValueKey('$selectedTool/$cachedPath'),operation:_v45Operation(selectedTool)!,
            values:_v45Settings,busy:isBusy,defaultScript:_v45Script(selectedOcrLangs)),
        if (selectedTool == 'PDF Ayır') _buildSplitOptions(),
        if (_v43Operation(selectedTool) != null && cachedPath != null)
          _PdfV43Options(key: ValueKey('$selectedTool/$cachedPath'), channel: _channel,
            path: cachedPath!, name: selectedName ?? 'Tospik.pdf',
            operation: _v43Operation(selectedTool)!, values: _v43Settings, busy: isBusy,
            onBusy: (v) { if (mounted) setState(() => isBusy = v); },
            pickImage: () async {
              final files = await _pickInputs('image/*', false);
              return files.isEmpty ? null : files.first;
            }),
        if (_extraToolIds.contains(selectedTool)) _buildExtraToolOptions(),

          if (statusMessage.isNotEmpty)
            Padding(padding: const EdgeInsets.all(12), child: Text(statusMessage)),
        ],
      )),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(16), child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(onPressed: canRun ? startFlow : null, icon: const Icon(Icons.play_arrow),
          label: Text(selectedTool == 'PDF Birleştir' ? 'Birleştir (${_toolInputs.length})' : selectedTool == 'PDF Ayır' ? 'PDF ayır' : selectedTool == 'PDF Sıkıştır' ? 'PDF sıkıştır' : selectedTool == 'PDF Organize Et' ? (_organizeEntries == null ? 'Sayfaları düzenle' : 'Düzenlenmiş PDF oluştur') : 'İşlemi başlat')),
      ))),
    ]);
  }

  void _toggleFavorite(ProcessedItem item) {
    setState(() { if (!_favorites.remove(item.path)) _favorites.add(item.path); });
    _persistFileIndex();
  }

  void _toggleSelection(ProcessedItem item) {
    setState(() { if (!_fileSelection.remove(item.path)) _fileSelection.add(item.path); });
  }

  Future<void> _moveToTrash(List<ProcessedItem> items) async {
    if (items.isEmpty || isBusy) return;
    final targets = items.map((i) => i.path).toSet();
    setState(() {
      _trashItems = [...items, ..._trashItems.where((i) => !targets.contains(i.path))];
      processedItems.removeWhere((i) => targets.contains(i.path));
      _fileSelection.clear();
    });
    await _persistFileIndex();
    _notify('${items.length} belge çöp kutusuna taşındı.');
  }

  Future<void> _restoreFiles(List<ProcessedItem> items) async {
    final targets = items.map((i) => i.path).toSet();
    setState(() {
      processedItems = [...items, ...processedItems];
      _trashItems.removeWhere((i) => targets.contains(i.path));
      _fileSelection.clear();
    });
    await _persistFileIndex();
  }

  Future<void> _deleteForever(List<ProcessedItem> items) async {
    if (items.isEmpty || isBusy) return;
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Kalıcı olarak sil?'),
      content: Text('${items.length} Tospik belge kopyası kalıcı olarak silinecek. Cihaza ayrıca indirdiğin dosyalar etkilenmez.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sil'))],
    ));
    if (confirmed != true || !mounted) return;
    setState(() => isBusy = true);
    try {
      final paths = items.map((i) => i.path).toSet();
      final failed = await _channel.invokeListMethod<String>('deleteArchivedDocuments', {'paths': paths.toList()});
      if (failed == null) throw StateError('Silme sonucu alınamadı.');
      final deleted = paths.difference(failed.toSet());
      if (!mounted) return;
      setState(() {
        _trashItems.removeWhere((i) => deleted.contains(i.path));
        _favorites.removeAll(deleted);
        _fileSelection.clear();
      });
      await _persistFileIndex();
      final previews = items.where((i) => deleted.contains(i.path)).expand((i) => i.pagePreviewPaths).toSet();
      if (previews.isNotEmpty) {
        try {
          await _channel.invokeListMethod<String>('deleteArchivedDocuments', {'paths': previews.toList()});
        } catch (_) { /* Document deletion has already succeeded. */ }
      }
      _notify(failed.isEmpty ? '${deleted.length} belge silindi.' : 'Bazı belgeler silinemedi.');
    } catch (e) { _notify('Silme hatası: $e'); }
    finally { if (mounted) setState(() => isBusy = false); }
  }

  Future<void> _renameItem(ProcessedItem item) async {
    if (isBusy) return;
    final ctrl = TextEditingController(text: item.name);
    final next = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Belge adını değiştir'),
      content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Dosya adı')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Kaydet'))],
    ));
    ctrl.dispose();
    if (next == null || next.isEmpty || !mounted || next == item.name) return;
    if (next.contains('/') || next.contains('\\') || next == '.' || next == '..') {
      _notify('Dosya adı geçersiz.'); return;
    }
    final dot = item.name.lastIndexOf('.');
    final ext = dot > 0 ? item.name.substring(dot) : '';
    final name = ext.isNotEmpty && !next.toLowerCase().endsWith(ext.toLowerCase()) ? '$next$ext' : next;
    final file = File(item.path);
    final target = '${file.parent.path}/$name';
    try {
      if (target != item.path && await File(target).exists()) {
        _notify('Bu ad zaten kullanılıyor.'); return;
      }
      final moved = target == item.path ? file : await file.rename(target);
      if (!mounted) return;
      setState(() {
        final index = processedItems.indexOf(item);
        if (index >= 0) processedItems[index] = ProcessedItem(path: moved.path, name: name,
          tool: item.tool, mimeType: item.mimeType, createdAt: item.createdAt,
          pagePreviewPaths: item.pagePreviewPaths, isImageScan: item.isImageScan);
        if (_favorites.remove(item.path)) _favorites.add(moved.path);
        _fileSelection.remove(item.path);
      });
      await _persistFileIndex();
    } catch (e) { _notify('Ad değiştirilemedi: $e'); }
  }

  Future<void> _chooseToolForFile(ProcessedItem item) async {
    final available = tools.where((t) => t.id != 'Metinden DOCX' && t.id != 'PDF Oluştur' &&
      (_mimeForTool(t.id) == item.mimeType ||
      (_mimeForTool(t.id) == 'image/*' && item.mimeType.startsWith('image/')))).toList();
    final selected = await showModalBottomSheet<String>(context: context,
      isScrollControlled: true, builder: (ctx) => SafeArea(child: SizedBox(
        height: MediaQuery.sizeOf(ctx).height * .65,
        child: Column(children: [
          const Padding(padding: EdgeInsets.all(14), child: Text('Belgeye uygulanacak araç', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          Expanded(child: available.isEmpty ? const Center(child: Text('Bu dosya türü için uygun araç bulunamadı.')) :
            ListView.builder(itemCount: available.length, itemBuilder: (_, i) => ListTile(
              leading: Icon(available[i].icon, color: available[i].color), title: Text(available[i].label),
              onTap: () => Navigator.pop(ctx, available[i].id)))),
        ]),
      )));
    if (selected != null && mounted) await _activateTool(selected, fromFiles: [item]);
  }

  void _fileAction(String action, ProcessedItem item) {
    switch (action) {
      case 'open': _viewItem(item); break;
      case 'external': openItem(item); break;
      case 'detail': _openScanDocumentDetail(item); break;
      case 'save': savePaths([item.path]); break;
      case 'share': sharePaths([item.path]); break;
      case 'favorite': _toggleFavorite(item); break;
      case 'rename': _renameItem(item); break;
      case 'trash': _moveToTrash([item]); break;
      case 'restore': _restoreFiles([item]); break;
      case 'delete': _deleteForever([item]); break;
      case 'merge': _activateTool('PDF Birleştir', fromFiles: [item]); break;
      case 'tools': _chooseToolForFile(item); break;
    }
  }

  Widget _fileRow(ProcessedItem item, {bool selectable = true}) {
    final selectionMode = selectable && _fileSelection.isNotEmpty;
    final checked = _fileSelection.contains(item.path);
    final trash = selectable && _showTrash;
    final bytes = File(item.path).existsSync() ? File(item.path).lengthSync() : null;
    return Card(margin: const EdgeInsets.only(bottom: 7), child: ListTile(
      selected: checked,
      onTap: selectionMode ? () => _toggleSelection(item) : trash ? () => _toggleSelection(item) : () => _viewItem(item),
      onLongPress: selectable && !isBusy ? () => _toggleSelection(item) : null,
      leading: selectionMode ? Checkbox(value: checked, onChanged: (_) => _toggleSelection(item)) :
        CircleAvatar(backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Text(item.ext, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
      title: Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text('${_formatSize(bytes)} • ${_formatDate(item.createdAt)}', maxLines: 2),
      trailing: selectionMode ? null : PopupMenuButton<String>(
        enabled: !isBusy, onSelected: (a) => _fileAction(a, item),
        itemBuilder: (_) => trash ? const [PopupMenuItem(value: 'restore', child: Text('Geri yükle')), PopupMenuItem(value: 'delete', child: Text('Kalıcı sil'))] : [
          const PopupMenuItem(value: 'open', child: Text('Önizle / aç')),
          const PopupMenuItem(value: 'external', child: Text('Başka uygulamada aç')),
          const PopupMenuItem(value: 'tools', child: Text('Araç uygula')),
          if (item.tool == 'Belge Tara') const PopupMenuItem(value: 'detail', child: Text('Tarama ayrıntıları')),
          if (item.ext == 'PDF') const PopupMenuItem(value: 'merge', child: Text('Birleştirmeye ekle')),
          PopupMenuItem(value: 'favorite', child: Text(_favorites.contains(item.path) ? 'Favoriden çıkar' : 'Favoriye ekle')),
          const PopupMenuItem(value: 'rename', child: Text('Yeniden adlandır')),
          const PopupMenuItem(value: 'save', child: Text('Cihaza kaydet')),
          const PopupMenuItem(value: 'share', child: Text('Paylaş')),
          const PopupMenuItem(value: 'trash', child: Text('Çöp kutusuna taşı')),
        ],
      ),
    ));
  }

  // Local copies remain in the existing private Tospik document library.
  // Device and cloud storage are accessed only through Android's file picker.
  void _configureFileSection(String section, {bool keepFilter = false}) {
    currentTab = 1;
    _filesOverview = false;
    _showTrash = section == 'trash';
    _onlyFavorites = section == 'favorites';
    _onlyProcessed = section == 'processed';
    _fileSelection.clear();
    _fileQuery = '';
    if (!keepFilter) filesFilter = 'Tümü';
  }

  void _openFileSection(String section) {
    if (isBusy) return;
    setState(() => _configureFileSection(section));
  }

  void _openStorageOverview() {
    if (isBusy) return;
    setState(() {
      _filesOverview = true;
      _showTrash = false;
      _onlyFavorites = false;
      _onlyProcessed = false;
      _fileSelection.clear();
      _fileQuery = '';
      filesFilter = 'Tümü';
    });
  }

  Future<void> _openCloudProvider(String name) async {
    if (isBusy) return;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$name dosyaları'),
        content: Text('$name uygulaması cihazında kurulu ve hesabın açık ise Android dosya seçicisinin yan menüsünden $name konumunu seç. Konum görünmüyorsa sağlayıcının uygulamasında hesabını aç veya dosyayı telefonuna indir. Tospik ayrı bir bulut hesabı bağlamaz; yalnızca seçtiğin dosyayı içe aktarır.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Dosya seçiciyi aç')),
        ],
      ),
    );
    if (proceed == true && mounted) await _importFiles();
  }

  Widget _storageCard(String title, IconData icon, String location) {
    final theme = Theme.of(context);
    return Expanded(child: Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isBusy ? null : () => _importFiles(startLocation: location),
        child: Padding(padding: const EdgeInsets.all(16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer, borderRadius: BorderRadius.circular(13)),
              child: Icon(icon, color: theme.colorScheme.onPrimaryContainer, size: 25)),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 3),
            Text('Dosya seç', style: theme.textTheme.bodySmall),
          ],
        )),
      ),
    ));
  }

  Widget _storageListRow(String label, IconData icon, int count, String section) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text('$count', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(width: 8),
        const Icon(Icons.chevron_right, size: 20),
      ]),
      onTap: isBusy ? null : () => _openFileSection(section),
    );
  }

  Widget _buildStorageOverview() {
    final processedCount = processedItems.where((i) => i.tool != 'İçe aktarıldı').length;
    final favoriteCount = processedItems.where((i) => _favorites.contains(i.path)).length;
    final cloudSources = <(String, IconData, Color)>[
      ('Google Drive', Icons.cloud_outlined, const Color(0xFF188038)),
      ('Dropbox', Icons.cloud_queue, const Color(0xFF0061FF)),
      ('OneDrive', Icons.cloud_outlined, const Color(0xFF0078D4)),
      ('SharePoint', Icons.folder_shared_outlined, const Color(0xFF087F8C)),
    ];
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
      if (isBusy) const LinearProgressIndicator(),
      Text('Cihazdaki dosyalar', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _storageCard('Dahili depolama', Icons.phone_android_outlined, 'internal'),
        const SizedBox(width: 10),
        _storageCard('İndirmeler', Icons.download_outlined, 'downloads'),
      ]),
      const SizedBox(height: 24),
      Text('Tospik arşivi', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      Card(margin: EdgeInsets.zero, child: Column(children: [
        _storageListRow('Tüm belgeler', Icons.folder_copy_outlined, processedItems.length, 'all'),
        const Divider(height: 1, indent: 56),
        _storageListRow('İşlem gören dosyalar', Icons.task_outlined, processedCount, 'processed'),
        const Divider(height: 1, indent: 56),
        _storageListRow('Favoriler', Icons.star_outline, favoriteCount, 'favorites'),
        const Divider(height: 1, indent: 56),
        _storageListRow('Çöp kutusu', Icons.delete_outline, _trashItems.length, 'trash'),
      ])),
      const SizedBox(height: 24),
      Text('Bulut depolama', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Text('Android’de kullanılabilen bulut sağlayıcılarından dosya seç.', style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 10),
      Card(margin: EdgeInsets.zero, child: Column(children: [
        for (var i = 0; i < cloudSources.length; i++) ...[
          if (i > 0) const Divider(height: 1, indent: 56),
          ListTile(
            leading: Icon(cloudSources[i].$2, color: cloudSources[i].$3),
            title: Text(cloudSources[i].$1),
            trailing: const Icon(Icons.open_in_new, size: 20),
            onTap: isBusy ? null : () => _openCloudProvider(cloudSources[i].$1),
          ),
        ],
      ])),
    ]);
  }

  Widget _buildFilesTab() {
    if (_filesOverview) return _buildStorageOverview();
    const filters = ['Tümü', 'PDF', 'DOCX', 'JPG', 'PNG', 'WEBP', 'TXT', 'PPTX', 'XLSX'];
    final base = _showTrash ? _trashItems : processedItems;
    final filtered = base.where((e) =>
      (_showTrash || !_onlyFavorites || _favorites.contains(e.path)) &&
      (!_onlyProcessed || e.tool != 'İçe aktarıldı') &&
      (filesFilter == 'Tümü' || e.ext == filesFilter) &&
      e.name.toLowerCase().contains(_fileQuery.trim().toLowerCase())).toList();
    final chosen = base.where((i) => _fileSelection.contains(i.path)).toList();
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: Column(children: [
        Row(children: [
          IconButton(tooltip: 'Depolama konumlarına dön', onPressed: isBusy ? null : _openStorageOverview,
            icon: const Icon(Icons.arrow_back)),
          Expanded(child: Text(_showTrash ? 'Çöp kutusu' : _onlyFavorites ? 'Favoriler' : _onlyProcessed ? 'İşlem gören dosyalar' : 'Tüm belgeler',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
          if (!_showTrash) IconButton(tooltip: 'Dosya ekle', onPressed: isBusy ? null : _importFiles, icon: const Icon(Icons.add_circle_outline)),
        ]),
        const SizedBox(height: 9),
        TextFormField(key: ValueKey((_showTrash, _onlyFavorites, _onlyProcessed)), initialValue: _fileQuery, onChanged: (v) => setState(() { _fileQuery = v; _fileSelection.clear(); }),
          decoration: InputDecoration(hintText: 'Dosya adı ara', prefixIcon: const Icon(Icons.search),
            isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)))),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          for (final f in filters) Padding(padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(label: Text(f), selected: filesFilter == f, onSelected: (_) => setState(() {
              filesFilter = f; _fileSelection.clear();
            }))),
          IconButton(tooltip: gridViewFiles ? 'Liste görünümü' : 'Izgara görünümü', icon: Icon(gridViewFiles ? Icons.view_list : Icons.grid_view),
            onPressed: () => setState(() => gridViewFiles = !gridViewFiles)),
        ])),
        if (chosen.isNotEmpty) Row(children: [
          Expanded(child: Text('${chosen.length} seçili')),
          IconButton(tooltip: 'Tümünü seç', onPressed: () => setState(() => _fileSelection.addAll(filtered.map((i) => i.path))), icon: const Icon(Icons.select_all)),
          PopupMenuButton<String>(
            enabled: !isBusy,
            onSelected: (a) {
              if (a == 'share') sharePaths(chosen.map((i) => i.path).toList());
              if (a == 'save') savePaths(chosen.map((i) => i.path).toList());
              if (a == 'trash') _moveToTrash(chosen);
              if (a == 'restore') _restoreFiles(chosen);
              if (a == 'delete') _deleteForever(chosen);
              if (a == 'merge') {
                setState(() => _fileSelection.clear());
                _activateTool('PDF Birleştir', fromFiles: chosen);
              }
            },
            itemBuilder: (_) => _showTrash ? const [PopupMenuItem(value: 'restore', child: Text('Geri yükle')), PopupMenuItem(value: 'delete', child: Text('Kalıcı sil'))] : [
              if (chosen.length >= 2 && chosen.every((i) => i.ext == 'PDF'))
                const PopupMenuItem(value: 'merge', child: Text('PDF birleştir')),
              const PopupMenuItem(value: 'save', child: Text('Cihaza kaydet')),
              const PopupMenuItem(value: 'share', child: Text('Paylaş')),
              const PopupMenuItem(value: 'trash', child: Text('Çöp kutusuna taşı')),
            ],
          ),
          IconButton(tooltip: 'Seçimi iptal et', onPressed: () => setState(() => _fileSelection.clear()), icon: const Icon(Icons.close)),
        ]),
      ])),
      if (isBusy) const LinearProgressIndicator(),
      Expanded(child: filtered.isEmpty
        ? Center(child: Text(_showTrash ? 'Çöp kutusu boş.' : 'Belge bulunamadı.'))
        : gridViewFiles
          ? GridView.builder(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), itemCount: filtered.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 8, mainAxisSpacing: 8, mainAxisExtent: 132),
            itemBuilder: (_, i) {
              final item = filtered[i];
              final chosen = _fileSelection.contains(item.path);
              return Card(child: InkWell(
                onTap: _fileSelection.isNotEmpty || _showTrash ? () => _toggleSelection(item) : () => _viewItem(item),
                onLongPress: isBusy ? null : () => _toggleSelection(item),
                child: Padding(padding: const EdgeInsets.all(10), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(chosen ? Icons.check_circle : Icons.insert_drive_file_outlined, size: 36,
                    color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 8),
                  Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                  Text(item.ext, style: Theme.of(context).textTheme.labelSmall),
                ])),
              ));
            })
          : ListView.builder(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), itemCount: filtered.length,
              itemBuilder: (_, i) => _fileRow(filtered[i]))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (!_indexReady) {
      body = const Center(child: CircularProgressIndicator());
    } else if (showProcessing) {
      body = _buildProcessingView();
    } else if (showCompleted) {
      body = _buildCompletedView();
    } else if (_toolSession) {
      body = _buildToolSession();
    } else {
      switch (currentTab) {
        case 0:
          body = _buildHomeTab();
          break;
        case 1:
          body = _buildFilesTab();
          break;
        case 2:
          body = _buildToolsTab();
          break;
        case 3:
          body = _buildScannerTab();
          break;
        default:
          body = _buildSettingsTab();
          break;
      }
    }

    final appTitle = switch (currentTab) {
      0 => _tr('home'),
      1 => _tr('files'),
      2 => _tr('tools'),
      3 => _tr('scanner'),
      _ => _tr('settings'),
    };

    final showFab = _indexReady && !showProcessing && !showCompleted && !_toolSession && currentTab == 3;

    return PopScope(
      canPop: !isBusy && !_toolSession && !showCompleted && _fileSelection.isEmpty && (currentTab != 1 || _filesOverview),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || isBusy) return;
        if (showCompleted) {
          setState(() => showCompleted = false);
        } else if (_toolSession) {
          _closeTool();
        } else if (_fileSelection.isNotEmpty) {
          setState(() => _fileSelection.clear());
        } else if (currentTab == 1 && !_filesOverview) {
          _openStorageOverview();
        }
      },
      child: Scaffold(
      appBar: AppBar(
        leading: _toolSession && !showProcessing ? BackButton(onPressed: isBusy ? null : _closeTool) : null,
        title: Text(showProcessing || showCompleted ? 'Tospik PDF' : _toolSession ? tools.firstWhere((t) => t.id == selectedTool).label : appTitle),
        centerTitle: false,
        actions: [
          if (!_toolSession && !showProcessing && !showCompleted && currentTab == 3)
            IconButton(tooltip: _tr('clear_cache'), onPressed: isBusy ? null : clearCache, icon: const Icon(Icons.cleaning_services_outlined)),
        ],
      ),
      body: Stack(
        children: [
          body,
          if (fabMenuOpen && showFab)
            Positioned(
              right: 16,
              bottom: 84,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FloatingActionButton.extended(heroTag: 'cam_fab', backgroundColor: Colors.white, foregroundColor: Colors.black87, onPressed: openLiveCameraScanner, icon: const Icon(Icons.photo_camera), label: const Text('Kamera')),
                  const SizedBox(height: 10),
                  FloatingActionButton.extended(heroTag: 'gal_fab', backgroundColor: Colors.white, foregroundColor: Colors.black87, onPressed: pickGalleryForScanner, icon: const Icon(Icons.photo_library), label: const Text('Galeri')),
                ],
              ),
            ),
        ],
      ),
      floatingActionButton: showFab
          ? FloatingActionButton(
              backgroundColor: const Color(0xFFE53935),
              foregroundColor: Colors.white,
              onPressed: () => setState(() => fabMenuOpen = !fabMenuOpen),
              child: Icon(fabMenuOpen ? Icons.close : Icons.add),
            )
          : null,
      bottomNavigationBar: (showProcessing || showCompleted || _toolSession)
          ? null
          : NavigationBar(
              selectedIndex: currentTab,
              indicatorColor: const Color(0xFFFFCDD2),
              onDestinationSelected: (i) {
                if (isBusy || !_indexReady) return;
                setState(() {
                  currentTab = i;
                  fabMenuOpen = false;
                  _fileSelection.clear();
                  if (i == 1) {
                    _filesOverview = true;
                    _showTrash = false;
                    _onlyFavorites = false;
                    _onlyProcessed = false;
                    filesFilter = 'Tümü';
                    _fileQuery = '';
                  }
                });
              },
              destinations: [
                NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: _tr('home')),
                NavigationDestination(icon: const Icon(Icons.folder_outlined), selectedIcon: const Icon(Icons.folder), label: _tr('files')),
                NavigationDestination(icon: const Icon(Icons.build_outlined), selectedIcon: const Icon(Icons.build), label: _tr('tools')),
                NavigationDestination(icon: const Icon(Icons.crop_free), selectedIcon: const Icon(Icons.document_scanner), label: _tr('scanner')),
                NavigationDestination(icon: const Icon(Icons.settings_outlined), selectedIcon: const Icon(Icons.settings), label: _tr('settings')),
              ],
            ),
      ),
    );
  }
}

class _ScannerTopCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color iconColor;
  final bool selected;
  final VoidCallback onTap;

  const _ScannerTopCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.iconColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? const Color(0xFFE53935) : Colors.grey.shade300, width: selected ? 2 : 1),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: iconColor, size: 30),
                const SizedBox(height: 8),
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ],
            ),
            if (count > 0)
              Positioned(
                right: 0,
                top: -4,
                child: CircleAvatar(
                  radius: 12,
                  backgroundColor: const Color(0xFFE3F2FD),
                  child: Text('$count', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CornerCropStepPage extends StatefulWidget {
  final ScanPageDraft page;
  final Future<List<Offset>> Function() onAutoDetect;
  final Future<bool> Function(List<Offset>)? onPrepare;

  const _CornerCropStepPage({required this.page, required this.onAutoDetect, this.onPrepare});

  @override
  State<_CornerCropStepPage> createState() => _CornerCropStepPageState();
}

class _CornerCropStepPageState extends State<_CornerCropStepPage> {
  late List<Offset> _corners;
  int? _draggingCornerIndex;
  int? _draggingEdgeIndex; // 0: üst, 1: sağ, 2: alt, 3: sol
  Offset? _lastPanLocal;
  Size? _imageSize;
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;
  bool _detecting = false;
  bool _imageFailed = false;
  bool _confirming = false;
  bool _preparing = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    final supplied = _validScanQuad(widget.page.corners);
    _corners = List<Offset>.from(supplied ? widget.page.corners : _fullScanFrame);
    _resolveImageSize();
    if (supplied && widget.page.captureFallback) {
      _notice = 'Canlı kamera çerçevesi aktarıldı. Köşeleri kontrol edin.';
    }
    if (!supplied) {
      if (widget.page.captureAnalyzed) {
        _notice = 'Belge algılanamadı. Köşeleri elle ayarlayın veya Kenarlık algıla seçeneğine dokunun.';
      } else {
        _autoDetect();
      }
    }
  }

  void _resolveImageSize() {
    final img = ResizeImage.resizeIfNeeded(1600, null, FileImage(File(widget.page.sourcePath)));
    final stream = img.resolve(const ImageConfiguration());
    final listener = ImageStreamListener((info, _) {
      final size = Size(info.image.width.toDouble(), info.image.height.toDouble());
      info.dispose();
      if (mounted) setState(() => _imageSize = size);
    }, onError: (Object error, StackTrace? stack) {
      if (mounted) setState(() => _imageFailed = true);
    });
    _imageStream = stream;
    _imageListener = listener;
    stream.addListener(listener);
  }

  @override
  void dispose() {
    final listener = _imageListener;
    if (listener != null) _imageStream?.removeListener(listener);
    super.dispose();
  }

  Future<void> _autoDetect() async {
    if (_detecting || _imageFailed || _preparing) return;
    setState(() { _detecting = true; _notice = null; });
    List<Offset> pts = <Offset>[];
    try { pts = await widget.onAutoDetect(); } catch (_) {}
    if (!mounted) return;
    setState(() {
      _detecting = false;
      if (_validScanQuad(pts)) {
        _corners = List<Offset>.from(pts);
      } else {
        _notice = 'Belge algılanamadı. Köşeleri elle ayarlayın.';
      }
    });
  }

  void _setCorners(List<Offset> next) {
    if (_validScanQuad(next)) {
      setState(() { _corners = next; _notice = null; });
    }
  }

  void _finishDrag() {
    _draggingCornerIndex = null;
    _draggingEdgeIndex = null;
    _lastPanLocal = null;
  }

  Future<void> _confirmCrop() async {
    if (_detecting || _imageFailed || _imageSize == null || _preparing || _confirming) return;
    final result = List<Offset>.from(_corners);
    final prepare = widget.onPrepare;
    if (prepare != null) {
      setState(() { _preparing = true; _notice = 'Sayfa hazırlanıyor…'; });
      var success = false;
      try { success = await prepare(result); } catch (_) {}
      if (!mounted) return;
      if (!success) {
        setState(() { _preparing = false; _notice = 'Sayfa hazırlanamadı. Tekrar deneyin.'; });
        return;
      }
    }
    if (mounted) Navigator.pop(context, result);
  }

  Future<void> _discard() async {
    if (_confirming || _preparing) return;
    _confirming = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Taramayı iptal et?'),
        content: const Text('Bu sayfadaki düzenlemeler kaydedilmeyecek.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('DÜZENLEMEYE DÖN')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('İPTAL ET')),
        ],
      ),
    );
    _confirming = false;
    if (ok == true && mounted) Navigator.pop(context);
  }

  double _distanceToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
    if (lenSq <= 0.0001) return (p - a).distance;
    final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq).clamp(0.0, 1.0);
    final proj = Offset(a.dx + t * ab.dx, a.dy + t * ab.dy);
    return (p - proj).distance;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<List<Offset>>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _discard();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF232428),
        body: SafeArea(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(onPressed: _discard, icon: const Icon(Icons.arrow_back, color: Colors.white)),
                  const Text('Belge kenarlarını ayarla', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ],
              ),
              if (_detecting || _preparing)
                const LinearProgressIndicator(minHeight: 2),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Text(_notice!, style: const TextStyle(color: Colors.white70)),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final container = Size(constraints.maxWidth, constraints.maxHeight);
                      final imageSize = _imageSize;
                      if (_imageFailed) {
                        return const Center(child: Text('Görsel açılamadı.', style: TextStyle(color: Colors.white)));
                      }
                      if (imageSize == null) return const Center(child: CircularProgressIndicator());
                      final imgRect = _containRect(container, imageSize);

                      List<Offset> screenPts() => _corners
                          .map((c) => Offset(
                                imgRect.left + c.dx * imgRect.width,
                                imgRect.top + c.dy * imgRect.height,
                              ))
                          .toList();

                      return GestureDetector(
                        onPanStart: (d) {
                          if (_detecting || _preparing) return;
                          final pts = screenPts();
                          _lastPanLocal = d.localPosition;
                          _draggingCornerIndex = null;
                          _draggingEdgeIndex = null;

                          var bestCorner = 0;
                          var bestCornerDist = double.infinity;
                          for (var i = 0; i < pts.length; i++) {
                            final dist = (pts[i] - d.localPosition).distance;
                            if (dist < bestCornerDist) {
                              bestCornerDist = dist;
                              bestCorner = i;
                            }
                          }
                          if (bestCornerDist < 42) {
                            _draggingCornerIndex = bestCorner;
                            return;
                          }

                          var bestEdge = 0;
                          var bestEdgeDist = double.infinity;
                          for (var i = 0; i < 4; i++) {
                            final dist = _distanceToSegment(
                              d.localPosition,
                              pts[i],
                              pts[(i + 1) % 4],
                            );
                            if (dist < bestEdgeDist) {
                              bestEdgeDist = dist;
                              bestEdge = i;
                            }
                          }
                          if (bestEdgeDist < 44) {
                            _draggingEdgeIndex = bestEdge;
                          }
                        },
                        onPanUpdate: (d) {
                          if (_detecting || _preparing) return;
                          final cIdx = _draggingCornerIndex;
                          if (cIdx != null) {
                            final nx = ((d.localPosition.dx - imgRect.left) / imgRect.width).clamp(0.0, 1.0);
                            final ny = ((d.localPosition.dy - imgRect.top) / imgRect.height).clamp(0.0, 1.0);
                            final next = List<Offset>.from(_corners);
                            next[cIdx] = Offset(nx, ny);
                            _setCorners(next);
                            _lastPanLocal = d.localPosition;
                            return;
                          }

                          final eIdx = _draggingEdgeIndex;
                          final prev = _lastPanLocal;
                          if (eIdx != null && prev != null) {
                            final dx = (d.localPosition.dx - prev.dx) / imgRect.width;
                            final dy = (d.localPosition.dy - prev.dy) / imgRect.height;
                            final i1 = eIdx;
                            final i2 = (eIdx + 1) % 4;
                            final next = List<Offset>.from(_corners);
                            for (final i in [i1, i2]) {
                              next[i] = Offset(
                                (next[i].dx + dx).clamp(0.0, 1.0),
                                (next[i].dy + dy).clamp(0.0, 1.0),
                              );
                            }
                            _setCorners(next);
                            _lastPanLocal = d.localPosition;
                          }
                        },
                        onPanEnd: (_) => _finishDrag(),
                        onPanCancel: _finishDrag,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColorFiltered(colorFilter: ColorFilter.matrix(_matrixForFilter(widget.page.filter, widget.page.contrast, widget.page.brightness)), child: Image.file(File(widget.page.sourcePath), fit: BoxFit.contain, cacheWidth: 1600, gaplessPlayback: true)),
                            CustomPaint(painter: _QuadOverlayPainter(_corners, imageRect: imgRect)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (widget.onPrepare != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(children: [
                    const Text('Filtre', style: TextStyle(color: Colors.white70)),
                    const Spacer(),
                    PopupMenuButton<ScanColorFilter>(
                      enabled: !_preparing,
                      initialValue: widget.page.colorFilterEnum,
                      tooltip: 'Bu sayfanın filtresini seç',
                      onSelected: (filter) => setState(() => widget.page.filter = filter.nativeKey),
                      itemBuilder: (_) => [
                        for (final filter in ScanColorFilter.values)
                          PopupMenuItem(value: filter, child: Text(filter.label)),
                      ],
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(widget.page.colorFilterEnum.label, style: const TextStyle(color: Colors.white)),
                        const Icon(Icons.arrow_drop_down, color: Colors.white),
                      ]),
                    ),
                  ]),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: _BottomBarBtn(
                        icon: Icons.open_in_full,
                        label: 'Tam kenarlık',
                        enabled: !_detecting && !_preparing && !_imageFailed && _imageSize != null,
                        onTap: () => _setCorners(List<Offset>.from(_fullScanFrame)),
                      ),
                    ),
                    Expanded(
                      child: _BottomBarBtn(
                        icon: Icons.grid_view_rounded,
                        label: 'Kenarlık algıla',
                        enabled: !_detecting && !_preparing && !_imageFailed && _imageSize != null,
                        onTap: _autoDetect,
                      ),
                    ),
                    SizedBox(
                      width: 60,
                      height: 60,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE53935), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        onPressed: _detecting || _preparing || _imageFailed || _imageSize == null ? null : _confirmCrop,
                        child: _preparing
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.check_rounded, color: Colors.white, size: 30),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanPageEditorScreen extends StatefulWidget {
  final ScanPageDraft page;
  final Future<List<Offset>> Function() onDetectCorners;
  final Future<String?> Function(ScanPageDraft draft, {int? maxSide}) onRenderCroppedPreview;

  const _ScanPageEditorScreen({
    required this.page,
    required this.onDetectCorners,
    required this.onRenderCroppedPreview,
  });

  @override
  State<_ScanPageEditorScreen> createState() => _ScanPageEditorScreenState();
}

class _ScanPageEditorScreenState extends State<_ScanPageEditorScreen> {
  late ScanPageDraft _draft;
  bool _rendering = false;
  int _revision = 0;
  String? _renderError;
  String? _thumbnailPath;
  String? _thumbnailGeometry;

  @override
  void initState() {
    super.initState();
    _draft = widget.page;
    _refreshPreview();
  }

  Future<void> _refreshPreview() async {
    _revision++;
    if (_rendering) return;
    setState(() { _rendering = true; _renderError = null; });
    while (mounted) {
      final revision = _revision;
      final geometry = '${_draft.corners}:${_draft.rotateDeg}:${_draft.distortionEnabled}';
      final thumbnailDraft = ScanPageDraft(
        id: _draft.id, sourcePath: _draft.sourcePath,
        filter: 'original', contrast: 1, brightness: 0,
        rotateDeg: _draft.rotateDeg, distortionEnabled: _draft.distortionEnabled,
        corners: List<Offset>.from(_draft.corners),
      );
      // The method channel serializes the current settings before its first await.
      final out = await widget.onRenderCroppedPreview(_draft);
      if (!mounted) return;
      if (revision != _revision) {
        if (out != null) { try { await File(out).delete(); } catch (_) {} }
        continue;
      }
      String? thumbnail;
      if (out != null && _thumbnailGeometry != geometry) {
        thumbnail = await widget.onRenderCroppedPreview(thumbnailDraft, maxSide: 300);
        if (!mounted) return;
        if (revision != _revision) {
          try { await File(out).delete(); } catch (_) {}
          if (thumbnail != null) { try { await File(thumbnail).delete(); } catch (_) {} }
          continue;
        }
      }
      setState(() {
        if (thumbnail != null) {
          _thumbnailPath = thumbnail;
          _thumbnailGeometry = geometry;
        }
        if (out != null && out.isNotEmpty) {
          _draft.processedPreviewPath = out;
          _renderError = null;
        } else {
          _renderError = 'Önizleme hazırlanamadı. Yeniden deneyin.';
        }
        _rendering = false;
      });
      return;
    }
  }

  Future<void> _adjustImage() async {
    var contrast = _draft.contrast.clamp(0.6, 2.0).toDouble();
    var brightness = _draft.brightness.clamp(-0.25, 0.25).toDouble();
    final apply = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
        title: const Text('Görüntü ayarları'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Kontrast: ${contrast.toStringAsFixed(2)}'),
          Slider(min: 0.6, max: 2.0, value: contrast, onChanged: (v) => update(() => contrast = v)),
          Text('Parlaklık: ${(brightness * 100).round()}'),
          Slider(min: -0.25, max: 0.25, value: brightness, onChanged: (v) => update(() => brightness = v)),
          TextButton(onPressed: () => update(() { contrast = 1; brightness = 0; }),
            child: const Text('Varsayılana dön')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('İptal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Uygula')),
        ],
      )),
    );
    if (!mounted || apply != true) return;
    setState(() { _draft.contrast = contrast; _draft.brightness = brightness; });
    await _refreshPreview();
  }

  @override
  Widget build(BuildContext context) {
    final previewPath = _draft.processedPreviewPath;
    final hasCroppedPreview = previewPath != null && previewPath.isNotEmpty && File(previewPath).existsSync();
    final canConfirm = !_rendering && _renderError == null && hasCroppedPreview;

    return Scaffold(
      backgroundColor: const Color(0xFF232428),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context, null)),
                  const Spacer(),
                  IconButton(onPressed: _rendering ? null : _adjustImage,
                    tooltip: 'Kontrast ve parlaklık', icon: const Icon(Icons.tune, color: Colors.white)),
                  TextButton(
                    onPressed: canConfirm ? () => Navigator.pop(context, _draft) : null,
                    child: const Text('KAYDET', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (hasCroppedPreview)
                      Image.file(File(previewPath!), fit: BoxFit.contain, gaplessPlayback: true)
                    else if (_rendering)
                      const Center(child: CircularProgressIndicator(color: Colors.white))
                    else
                      const Center(child: Text('Önizleme yok', style: TextStyle(color: Colors.white70))),
                    if (_rendering && hasCroppedPreview)
                      const Positioned(
                        top: 8,
                        right: 8,
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (_renderError != null)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: Text(_renderError!, style: const TextStyle(color: Colors.white70))),
                  TextButton(onPressed: _refreshPreview, child: const Text('Tekrar dene')),
                ],
              ),
            SizedBox(
              height: 92,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                scrollDirection: Axis.horizontal,
                itemCount: ScanColorFilter.values.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final f = ScanColorFilter.values[i];
                  final active = _draft.colorFilterEnum == f;
                  final thumbPath = _thumbnailPath ?? _draft.sourcePath;
                  return GestureDetector(
                    onTap: () async {
                      setState(() => _draft.filter = f.nativeKey);
                      await _refreshPreview();
                    },
                    child: Column(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: active ? Colors.white : Colors.white24, width: active ? 2.5 : 1),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ColorFiltered(
                                colorFilter: ColorFilter.matrix(_matrixForFilter(f.nativeKey, _draft.contrast, _draft.brightness)),
                                child: Image.file(File(thumbPath), key: ValueKey('${thumbPath}_${f.nativeKey}'), fit: BoxFit.cover, cacheWidth: 160),
                              ),
                              if (active)
                                Container(color: Colors.black38, child: const Icon(Icons.check_circle, color: Colors.white, size: 24)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(f.label, style: TextStyle(color: active ? Colors.white : Colors.white70, fontSize: 11)),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 18),
              child: Row(
                children: [
                  Expanded(
                    child: _BottomBarBtn(
                      icon: Icons.crop_free,
                      label: 'Kenar\nalgılama',
                      onTap: () async {
                        final res = await Navigator.push<List<Offset>>(
                          context,
                          MaterialPageRoute(builder: (_) => _CornerCropStepPage(page: _draft, onAutoDetect: widget.onDetectCorners)),
                        );
                        if (res != null && _validScanQuad(res) && mounted) {
                          setState(() => _draft.corners = res);
                          await _refreshPreview();
                        }
                      },
                    ),
                  ),
                  Expanded(
                    child: _BottomBarBtn(
                      icon: Icons.rotate_right,
                      label: 'Döndür',
                      onTap: () async {
                        setState(() => _draft.rotateDeg = (_draft.rotateDeg + 90) % 360);
                        await _refreshPreview();
                      },
                    ),
                  ),
                  Expanded(
                    child: _BottomBarBtn(
                      icon: Icons.grid_on,
                      label: _draft.distortionEnabled ? 'Perspektif\naçık' : 'Perspektif\nkapalı',
                      onTap: () async {
                        setState(() => _draft.distortionEnabled = !_draft.distortionEnabled);
                        await _refreshPreview();
                      },
                    ),
                  ),
                  SizedBox(
                    width: 58,
                    height: 58,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE53935), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      onPressed: canConfirm ? () => Navigator.pop(context, _draft) : null,
                      child: const Icon(Icons.check_rounded, color: Colors.white, size: 28),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomBarBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool enabled;

  const _BottomBarBtn({required this.icon, required this.label, required this.onTap, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    final color = enabled ? Colors.white : Colors.white30;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(label, textAlign: TextAlign.center, style: TextStyle(color: color, fontSize: 10.5, height: 1.1)),
          ],
        ),
      ),
    );
  }
}

class _QuadOverlayPainter extends CustomPainter {
  final List<Offset> corners;
  final Rect? imageRect;
  const _QuadOverlayPainter(this.corners, {this.imageRect});

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint, {double dash = 8, double gap = 6}) {
    final diff = end - start;
    final len = diff.distance;
    if (len <= 0) return;
    final dir = diff / len;
    double dist = 0;
    while (dist < len) {
      final dEnd = math.min(dist + dash, len);
      canvas.drawLine(start + dir * dist, start + dir * dEnd, paint);
      dist += dash + gap;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (corners.length != 4) return;
    final rect = imageRect ?? (Offset.zero & size);
    final pts = corners.map((c) => Offset(rect.left + c.dx * rect.width, rect.top + c.dy * rect.height)).toList();
    final path = Path()
      ..moveTo(pts[0].dx, pts[0].dy)
      ..lineTo(pts[1].dx, pts[1].dy)
      ..lineTo(pts[2].dx, pts[2].dy)
      ..lineTo(pts[3].dx, pts[3].dy)
      ..close();

    final outer = Path()..addRect(Offset.zero & size);
    final mask = Path.combine(PathOperation.difference, outer, path);
    canvas.drawPath(mask, Paint()..color = Colors.black.withValues(alpha: 0.32));

    final borderPaint = Paint()
      ..color = const Color(0xFF7E57C2)
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, borderPaint);

    final gridPaint = Paint()
      ..color = const Color(0xFF9575CD).withValues(alpha: 0.85)
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;
    for (final t in [1 / 3, 2 / 3]) {
      _drawDashedLine(canvas, Offset.lerp(pts[0], pts[1], t)!, Offset.lerp(pts[3], pts[2], t)!, gridPaint);
      _drawDashedLine(canvas, Offset.lerp(pts[0], pts[3], t)!, Offset.lerp(pts[1], pts[2], t)!, gridPaint);
    }

    final midFill = Paint()..color = const Color(0xFF7E57C2);
    final midInner = Paint()..color = Colors.white;
    for (var i = 0; i < 4; i++) {
      final mid = Offset.lerp(pts[i], pts[(i + 1) % 4], 0.5)!;
      canvas.drawCircle(mid, 6.5, midFill);
      canvas.drawCircle(mid, 2.5, midInner);
    }

    for (final p in pts) {
      canvas.drawCircle(p, 11, Paint()..color = const Color(0xFF7E57C2));
      canvas.drawCircle(p, 4.5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _QuadOverlayPainter oldDelegate) => true;
}

class _AutoScanFramePainter extends CustomPainter {
  final List<Offset> corners;
  final bool docFound;
  final bool autoScan;

  const _AutoScanFramePainter({
    required this.corners,
    required this.docFound,
    required this.autoScan,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!docFound || corners.length != 4) {
      const inset = 28.0;
      const len = 34.0;
      final guidePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      const l = inset;
      const t = inset;
      final r = size.width - inset;
      final b = size.height - inset;

      canvas.drawLine(Offset(l, t), Offset(l + len, t), guidePaint);
      canvas.drawLine(Offset(l, t), Offset(l, t + len), guidePaint);
      canvas.drawLine(Offset(r, t), Offset(r - len, t), guidePaint);
      canvas.drawLine(Offset(r, t), Offset(r, t + len), guidePaint);
      canvas.drawLine(Offset(r, b), Offset(r - len, b), guidePaint);
      canvas.drawLine(Offset(r, b), Offset(r, b - len), guidePaint);
      canvas.drawLine(Offset(l, b), Offset(l + len, b), guidePaint);
      canvas.drawLine(Offset(l, b), Offset(l, b - len), guidePaint);
      return;
    }

    final pts = corners
        .map((c) => Offset(c.dx.clamp(0.0, 1.0) * size.width, c.dy.clamp(0.0, 1.0) * size.height))
        .toList();
    final quadPath = Path()
      ..moveTo(pts[0].dx, pts[0].dy)
      ..lineTo(pts[1].dx, pts[1].dy)
      ..lineTo(pts[2].dx, pts[2].dy)
      ..lineTo(pts[3].dx, pts[3].dy)
      ..close();

    final outer = Path()..addRect(Offset.zero & size);
    final mask = Path.combine(PathOperation.difference, outer, quadPath);
    canvas.drawPath(mask, Paint()..color = Colors.black.withValues(alpha: 0.35));
    canvas.drawPath(quadPath, Paint()..color = Colors.white.withValues(alpha: 0.10));
    canvas.drawPath(
      quadPath,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 3.2
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _AutoScanFramePainter oldDelegate) => true;
}

class _LiveCameraScannerPage extends StatefulWidget {
  final MethodChannel channel;
  final List<ScanPageDraft> pages;
  final _ScanSessionSettings settings;
  final List<Offset> previousLiveCorners;
  final bool waitForNext;

  const _LiveCameraScannerPage({required this.channel, required this.pages,
    required this.settings, required this.previousLiveCorners, required this.waitForNext});

  @override
  State<_LiveCameraScannerPage> createState() => _LiveCameraScannerPageState();
}

class _LiveCameraScannerPageState extends State<_LiveCameraScannerPage> {
  bool _capturing = false;
  bool _ready = false;
  bool _leaving = false;
  late bool _autoScan = widget.settings.autoScan;
  late bool _flashOff = widget.settings.flashOff;
  late bool _awaitingNext = widget.waitForNext;
  DateTime? _readySince;
  int _nextEvidence = 0;
  bool _docFound = false;
  bool _stable = false;
  bool _polling = false;
  String? _error;
  String _hintText = 'Belge aranıyor...';
  List<Offset> _liveCorners = const [];
  Timer? _livePollTimer;

  String get _flashModeName => _flashOff ? 'off' : 'auto';

  @override
  void initState() {
    super.initState();
    _syncFlashMode();
    _syncAutoCaptureFlag();
    _startLiveStatePolling();
  }

  @override
  void dispose() {
    _leaving = true;
    _livePollTimer?.cancel();
    super.dispose();
  }

  Future<void> _syncFlashMode() async {
    widget.settings.flashOff = _flashOff;
    try {
      await widget.channel.invokeMethod<void>('setFlashMode', {'mode': _flashModeName});
    } catch (_) {}
  }

  Future<void> _syncAutoCaptureFlag() async {
    widget.settings.autoScan = _autoScan;
    try {
      await widget.channel.invokeMethod<void>('setAutoCaptureEnabled', {'enabled': _autoScan});
    } catch (_) {}
  }

  void _startLiveStatePolling() {
    _livePollTimer?.cancel();
    _livePollTimer = Timer.periodic(const Duration(milliseconds: 220), (_) async {
      if (!mounted || _capturing || _polling || _leaving || ModalRoute.of(context)?.isCurrent != true) return;
      _polling = true;
      try {
        final state = await widget.channel.invokeMapMethod<String, dynamic>('getLiveScanState');
        if (!mounted || _leaving || _capturing || state == null || ModalRoute.of(context)?.isCurrent != true) return;

        final detected = state['detected'] == true;
        final stable = state['stable'] == true;
        final shouldAuto = state['shouldAutoCapture'] == true;
        final statusText = (state['statusText'] as String?) ?? 'Belge aranıyor...';

        final rawCorners = state['corners'];
        final parsed = <Offset>[];
        if (rawCorners is List && rawCorners.length == 4) {
          for (final item in rawCorners) {
            if (item is List && item.length >= 2) {
              parsed.add(Offset(
                (item[0] as num).toDouble().clamp(0.0, 1.0),
                (item[1] as num).toDouble().clamp(0.0, 1.0),
              ));
            }
          }
        }

        final ready = state['ready'] == true;
        final valid = detected && _validScanQuad(parsed);
        if (ready) {
          _readySince ??= DateTime.now();
          if (_awaitingNext && DateTime.now().difference(_readySince!).inMilliseconds >= 900) {
            final last = widget.previousLiveCorners;
            final moved = valid && _validScanQuad(last) &&
              List<double>.generate(4, (i) => (parsed[i] - last[i]).distance).any((delta) => delta > 0.075);
            // Do not immediately scan the same page after remount. A removed
            // or moved document (or the explicit ready action) rearms auto.
            _nextEvidence = (!valid || moved) ? _nextEvidence + 1 : 0;
            if (_nextEvidence >= 3) _awaitingNext = false;
          }
        }
        setState(() {
          _ready = ready;
          if (!_ready && state['error'] is String) _error = state['error'] as String;
          _docFound = valid;
          _stable = _docFound && stable;
          _liveCorners = _docFound ? parsed : const [];
          _hintText = !_ready ? statusText : !_autoScan
              ? 'Belgeyi çerçeveye hizalayın ve çekin.'
              : _awaitingNext ? 'Sonraki sayfayı yerleştirin.' : statusText;
        });

        if (_autoScan && !_awaitingNext && shouldAuto && _docFound && !_capturing) {
          await _capture(automatic: true);
        }
      } catch (_) {
      } finally {
        _polling = false;
      }
    });
  }

  Future<void> _capture({bool automatic = false}) async {
    if (_capturing || _leaving || !_ready) return;
    _livePollTimer?.cancel();
    final liveSeed = List<Offset>.of(_liveCorners);
    setState(() {
      _capturing = true;
      _error = null;
      _hintText = 'Netleniyor, sabit tutun...';
    });
    try {
      final photo = await widget.channel.invokeMapMethod<String, dynamic>(
        'captureLiveCameraFrame',
        {'flashMode': _flashModeName, 'automatic': automatic},
      );
      if (!mounted || _leaving || ModalRoute.of(context)?.isCurrent != true) return;
      final path = photo?['path'] as String?;
      if (path != null && path.isNotEmpty) {
        _leaving = true;
        Navigator.pop(context, _CapturedScan(path, _readScanQuad(photo?['corners']),
          photo?['source'] == 'live', liveSeed));
      } else {
        setState(() {
          _capturing = false;
          _autoScan = false;
          _error = 'Kare yakalanamadı. Manuel çekimi deneyin.';
        });
        _syncAutoCaptureFlag();
        _startLiveStatePolling();
      }
    } on PlatformException catch (e) {
      if (!mounted || _leaving) return;
      if (e.code == 'SCAN_MOVED') {
        setState(() {
          _capturing = false;
          _hintText = 'Belgeyi sabit tutun.';
        });
        _startLiveStatePolling();
        return;
      }
      setState(() {
        _capturing = false;
        _autoScan = false;
        _error = e.message ?? e.code;
      });
      _syncAutoCaptureFlag();
      _startLiveStatePolling();
    } catch (e) {
      if (!mounted || _leaving) return;
      setState(() { _capturing = false; _autoScan = false; _error = 'Fotoğraf işlenemedi: $e'; });
      _syncAutoCaptureFlag();
      _startLiveStatePolling();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<_CapturedScan>(
      canPop: !_capturing,
      child: Scaffold(
      backgroundColor: const Color(0xFF1E1F24),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: _capturing ? null : () { _leaving = true; Navigator.pop(context); }),
                  const Text('Belge tara', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 17)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 22),
                  ),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Material(color: Colors.red.shade700, borderRadius: BorderRadius.circular(10), child: Padding(padding: const EdgeInsets.all(10), child: Text(_error!, style: const TextStyle(color: Colors.white)))),
              ),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 3 / 4,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const AndroidView(viewType: 'tospik/camerax_preview'),
                        LayoutBuilder(builder: (_, bounds) => GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTapDown: _capturing ? null : (details) async {
                            try { await widget.channel.invokeMethod<void>('focusLiveCameraAt', {
                              'x': (details.localPosition.dx / bounds.maxWidth).clamp(0.0, 1.0),
                              'y': (details.localPosition.dy / bounds.maxHeight).clamp(0.0, 1.0),
                            }); } catch (_) {}
                          },
                        )),
                        if (!_ready && _error == null)
                          const IgnorePointer(child: Center(child: CircularProgressIndicator(color: Colors.white))),
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _AutoScanFramePainter(
                              corners: _liveCorners,
                              docFound: _docFound,
                              autoScan: _autoScan,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _hintText,
              style: TextStyle(
                color: _docFound ? Colors.white : Colors.white70,
                fontSize: 13.5,
                fontWeight: _docFound ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            if (_autoScan && _awaitingNext && _ready && !_capturing)
              TextButton(onPressed: () => setState(() { _awaitingNext = false; _nextEvidence = 0; }),
                child: const Text('Yeni sayfa hazır', style: TextStyle(color: Colors.white))),
            if (widget.pages.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.file(File(widget.pages.last.processedPreviewPath ?? widget.pages.last.sourcePath),
                      width: 42, height: 52, fit: BoxFit.cover, cacheWidth: 160,
                      errorBuilder: (_, __, ___) => const Icon(Icons.description, color: Colors.white)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text('${widget.pages.length} sayfa hazır',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                  FilledButton.icon(
                    onPressed: _capturing ? null : () { _leaving = true; Navigator.pop(context); },
                    icon: const Icon(Icons.check_rounded), label: const Text('Bitir')),
                ]),
              ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 22),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      IconButton(
                        icon: Icon(_flashOff ? Icons.flash_off : Icons.flash_auto, color: Colors.white),
                        onPressed: _capturing ? null : () {
                          setState(() => _flashOff = !_flashOff);
                          _syncFlashMode();
                        },
                      ),
                      Text(_flashOff ? 'Flaş kapalı' : 'Otomatik', style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                    ],
                  ),
                  GestureDetector(
                    onTap: _capturing || !_ready ? null : () => _capture(),
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _stable && _docFound ? const Color(0xFF34C759) : Colors.white,
                          width: 5,
                        ),
                        color: _capturing || !_ready ? Colors.grey : Colors.white,
                      ),
                      child: _capturing ? const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()) : null,
                    ),
                  ),
                  Column(
                    children: [
                      IconButton(
                        icon: Icon(_autoScan ? Icons.autorenew : Icons.sync_disabled, color: _autoScan ? Colors.white : Colors.white54),
                        onPressed: _capturing ? null : () {
                          setState(() {
                            _autoScan = !_autoScan;
                            if (_autoScan) _awaitingNext = false;
                            _hintText = _autoScan ? 'Belge aranıyor...' : 'Belgeyi çerçeveye hizalayın ve çekin.';
                          });
                          _syncAutoCaptureFlag();
                        },
                      ),
                      Text(_autoScan ? 'Otomatik tarama' : 'Manuel çekim', style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ));
  }
}


class _ScanBatchPage extends StatefulWidget {
  final List<ScanPageDraft> initialPages;
  final Future<List<ScanPageDraft>> Function(List<ScanPageDraft>) capture;
  final Future<List<ScanPageDraft>> Function() gallery;
  final Future<ScanPageDraft?> Function(ScanPageDraft) edit;
  const _ScanBatchPage({required this.initialPages, required this.capture, required this.gallery, required this.edit});
  @override
  State<_ScanBatchPage> createState() => _ScanBatchPageState();
}

class _ScanBatchPageState extends State<_ScanBatchPage> {
  late final List<ScanPageDraft> _pages = List.of(widget.initialPages);
  bool _busy = false;
  bool _organize = false;
  int _selected = 0;
  void _movePage(int delta) {
    if (_busy || _pages.isEmpty) return;
    setState(() => _selected = (_selected + delta).clamp(0, _pages.length - 1).toInt());
  }
  Future<void> _editPage(int index) async {
    final updated = await widget.edit(_pages[index]);
    if (mounted && updated != null) setState(() => _pages[index] = updated);
  }
  Widget _pageReview() {
    if (_pages.isEmpty) return const Center(child: Text('Yeni sayfa ekleyin.'));
    final index = _selected.clamp(0, _pages.length - 1).toInt();
    final page = _pages[index];
    return Column(children: [
      Expanded(child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: (details) {
            final velocity = details.primaryVelocity ?? 0;
            if (velocity.abs() > 100) _movePage(velocity < 0 ? 1 : -1);
          },
          child: Center(child: Image.file(File(page.processedPreviewPath ?? page.sourcePath),
            key: ValueKey(page.processedPreviewPath ?? page.sourcePath),
            fit: BoxFit.contain, cacheWidth: 1300,
            errorBuilder: (_, __, ___) => const Text('Sayfa önizlemesi açılamadı.'))),
        ),
      )),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(onPressed: index > 0 && !_busy ? () => _movePage(-1) : null,
          icon: const Icon(Icons.chevron_left), tooltip: 'Önceki sayfa'),
        Text('${index + 1} / ${_pages.length}', style: const TextStyle(fontWeight: FontWeight.w600)),
        IconButton(onPressed: index < _pages.length - 1 && !_busy ? () => _movePage(1) : null,
          icon: const Icon(Icons.chevron_right), tooltip: 'Sonraki sayfa'),
      ]),
      TextButton.icon(onPressed: _busy ? null : () => _act(() => _editPage(index)),
        icon: const Icon(Icons.tune), label: const Text('Sayfayı düzenle')),
    ]);
  }
  bool _confirmingClose = false;
  Future<void> _confirmDiscard() async {
    if (_busy || _confirmingClose) return;
    if (_pages.isEmpty) { Navigator.pop(context); return; }
    _confirmingClose = true;
    final discard = await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Taramayı bırak?'),
      content:Text('${_pages.length} kaydedilmemiş sayfa silinecek.'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Devam et')),
        TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Taramayı bırak')),
      ],
    ));
    _confirmingClose = false;
    if(mounted && discard == true) Navigator.pop(context);
  }
  Future<void> _act(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try { await action(); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Sayfa hatası: $e'))); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) {
    return PopScope<List<ScanPageDraft>>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) { if(!didPop) _confirmDiscard(); },
      child: Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: _busy ? null : _confirmDiscard),
        title: Text('Tarama • ${_pages.length} sayfa'),
        actions: [IconButton(
          onPressed: _busy ? null : () => setState(() => _organize = !_organize),
          icon: Icon(_organize ? Icons.description_outlined : Icons.format_list_numbered),
          tooltip: _organize ? 'Sayfa önizlemesi' : 'Sayfaları sırala ve sil',
        )]),
      body: Column(children: [
        if (_organize)
          const Padding(padding: EdgeInsets.all(14), child: Text('Sayfaları sürükleyerek sırala.')),
        Expanded(child: !_organize ? _pageReview() : ReorderableListView.builder(
          itemCount: _pages.length,
          buildDefaultDragHandles: false,
          onReorder: (oldIndex, newIndex) {
            if (_busy) return;
            setState(() { if (newIndex > oldIndex) newIndex--; _pages.insert(newIndex, _pages.removeAt(oldIndex)); _selected = newIndex; });
          },
          itemBuilder: (_, i) {
            final page = _pages[i];
            return Card(key: ValueKey(page.id), margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: ListTile(
                leading: Image.file(File(page.processedPreviewPath ?? page.sourcePath), width: 52, height: 66, fit: BoxFit.contain, cacheWidth: 200, errorBuilder: (_, __, ___) => const Icon(Icons.description)),
                title: Text('Sayfa ${i+1}'),
                subtitle: TextButton(onPressed: _busy ? null : () => _act(() => _editPage(i)),
                  child: const Text('Düzenle / yeniden kırp')),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(onPressed: _busy ? null : () => setState(() { _pages.removeAt(i); _selected = _pages.isEmpty ? 0 : _selected.clamp(0, _pages.length - 1).toInt(); }), icon: const Icon(Icons.delete_outline), tooltip: 'Sil'),
                  if (!_busy) ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle)),
                ]),
              ));
          },
        )),
        SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : () => _act(() async {
              final pages = await widget.capture(List<ScanPageDraft>.of(_pages));
              if (mounted) setState(() => _pages.addAll(pages));
            }), icon: const Icon(Icons.add_a_photo), label: const Text('Taramaya devam'))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : () => _act(() async {
              final pages = await widget.gallery();
              if (mounted) setState(() => _pages.addAll(pages));
            }), icon: const Icon(Icons.photo_library), label: const Text('Galeri'))),
          ]),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _busy || _pages.isEmpty ? null : () => Navigator.pop(context, List<ScanPageDraft>.of(_pages)), icon: const Icon(Icons.picture_as_pdf), label: Text('${_pages.length} sayfayı kaydet'))),
        ]))),
      ]),
    ));
  }
}

class _ScanSaveConfig {
  final String docName;
  final bool saveAsPdf;
  const _ScanSaveConfig(this.docName, this.saveAsPdf);
}

class _ScanSaveDialog extends StatefulWidget {
  final String defaultName;
  final int pageCount;
  const _ScanSaveDialog({required this.defaultName, required this.pageCount});

  @override
  State<_ScanSaveDialog> createState() => _ScanSaveDialogState();
}

class _ScanSaveDialogState extends State<_ScanSaveDialog> {
  late final TextEditingController _ctrl = TextEditingController(text: widget.defaultName);
  bool _saveAsPdf = true;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.pageCount} sayfa hazır'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: _ctrl, decoration: const InputDecoration(labelText: 'Belge adı', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _saveAsPdf,
            onChanged: (v) => setState(() => _saveAsPdf = v ?? true),
            title: const Row(
              children: [
                Text('PDF olarak kaydet'),

              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal', style: TextStyle(color: Color(0xFFE53935)))),
        TextButton(
          onPressed: () {
            final name = _ctrl.text.trim();
            Navigator.pop(context, _ScanSaveConfig(name.isEmpty ? widget.defaultName : name, _saveAsPdf));
          },
          child: const Text('Devam', style: TextStyle(color: Color(0xFFE53935), fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

class _ScanDocumentDetailPage extends StatefulWidget {
  final ProcessedItem item;
  final MethodChannel channel;
  final VoidCallback onOpenFile;
  final VoidCallback onShareFile;
  final VoidCallback onSaveFile;
  final VoidCallback onAddPageFromCamera;
  final void Function(String newPath, String newName)? onRenamed;

  const _ScanDocumentDetailPage({
    required this.item,
    required this.channel,
    required this.onOpenFile,
    required this.onShareFile,
    required this.onSaveFile,
    required this.onAddPageFromCamera,
    this.onRenamed,
  });

  @override
  State<_ScanDocumentDetailPage> createState() => _ScanDocumentDetailPageState();
}

class _ScanDocumentDetailPageState extends State<_ScanDocumentDetailPage> {
  late String _docName;
  late String _docPath;

  @override
  void initState() {
    super.initState();
    _docName = widget.item.name.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
    _docPath = widget.item.path;
  }

  Future<void> _rename() async {
    final ctrl = TextEditingController(text: _docName);
    final next = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yeniden adlandır'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Belge adı')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Tamam')),
        ],
      ),
    );
    ctrl.dispose();
    if (next == null || next.isEmpty) return;
    final file = File(_docPath);
    if (!await file.exists()) return;
    if (next.contains('/') || next.contains('\\') || next == '.' || next == '..') {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Geçersiz belge adı.')));
      return;
    }
    final cleanPdf = next.toLowerCase().endsWith('.pdf') ? next : '$next.pdf';
    final target = '${file.parent.path}/$cleanPdf';
    if (target == _docPath) return;
    if (await File(target).exists()) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bu ad zaten kullanılıyor.')));
      return;
    }
    final renamed = await file.rename(target);
    if (!mounted) return;
    setState(() {
      _docPath = renamed.path;
      _docName = next;
    });
    widget.onRenamed?.call(renamed.path, cleanPdf);
  }

  Future<void> _ocr() async {
    final res = await widget.channel.invokeMapMethod<String, dynamic>('ocrPdfExtract', {'cachedPath': _docPath, 'sourceName': '$_docName.pdf'});
    if (!mounted) return;
    final text = (res?['text'] as String?) ?? '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Image to Text (OCR)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ConstrainedBox(constraints: const BoxConstraints(maxHeight: 360), child: SingleChildScrollView(child: SelectableText(text.isEmpty ? 'Metin bulunamadı.' : text))),
              const SizedBox(height: 12),
              FilledButton(onPressed: () { Clipboard.setData(ClipboardData(text: text)); Navigator.pop(ctx); }, child: const Text('Metni Kopyala')),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final previews = widget.item.pagePreviewPaths;
    return Scaffold(
      appBar: AppBar(title: Text(_docName)),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFE53935),
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.pop(context);
          widget.onAddPageFromCamera();
        },
        tooltip: 'Yeni tarama',
        child: const Icon(Icons.document_scanner),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < (previews.isEmpty ? 1 : previews.length); i++)
                SizedBox(
                  width: 128,
                  child: Column(
                    children: [
                      InkWell(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _FullScreenPageViewer(path: previews.isNotEmpty ? previews[i] : null, pdfPath: _docPath))),
                        child: Container(
                          height: 170,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey.shade300), color: Colors.white),
                          clipBehavior: Clip.antiAlias,
                          child: previews.isNotEmpty
                              ? Image.file(File(previews[i]), fit: BoxFit.cover, cacheWidth: 320)
                              : const Center(child: Icon(Icons.picture_as_pdf, size: 44, color: Color(0xFFE53935))),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('Sayfa ${i + 1}', style: const TextStyle(fontWeight: FontWeight.w500)),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert),
                        onSelected: (v) {
                          if (v == 'open') widget.onOpenFile();
                          if (v == 'share') widget.onShareFile();
                          if (v == 'save') widget.onSaveFile();
                          if (v == 'ocr') _ocr();
                          if (v == 'rename') _rename();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'open', child: Text('PDF aç')),
                          PopupMenuItem(value: 'share', child: Text('Paylaş')),
                          PopupMenuItem(value: 'save', child: Text('Kaydet')),
                          PopupMenuItem(value: 'ocr', child: Text('Image to Text')),
                          PopupMenuItem(value: 'rename', child: Text('Yeniden adla')),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FullScreenPageViewer extends StatelessWidget {
  final String? path;
  final String pdfPath;

  const _FullScreenPageViewer({this.path, required this.pdfPath});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF8E8E93),
      appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0),
      body: Center(
        child: path != null
            ? InteractiveViewer(child: Image.file(File(path!), fit: BoxFit.contain))
            : const Icon(Icons.picture_as_pdf, size: 96, color: Colors.white),
      ),
    );
  }
}

class _SignaturePadDialog extends StatefulWidget {
  const _SignaturePadDialog();

  @override
  State<_SignaturePadDialog> createState() => _SignaturePadDialogState();
}

class _SignaturePadDialogState extends State<_SignaturePadDialog> {
  final List<List<Offset>> _strokes = [];

  Future<void> _exportPng() async {
    if (_strokes.isEmpty) {
      Navigator.pop(context);
      return;
    }
    final points = _strokes.expand((s) => s).toList();
    if (points.isEmpty) return;
    final minX = points.map((p) => p.dx).reduce(math.min);
    final maxX = points.map((p) => p.dx).reduce(math.max);
    final minY = points.map((p) => p.dy).reduce(math.min);
    final maxY = points.map((p) => p.dy).reduce(math.max);
    final scale = 600.0 / math.max(maxX-minX+16, maxY-minY+16);
    final w = ((maxX-minX+16)*scale).ceil();
    final h = ((maxY-minY+16)*scale).ceil();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(scale)..translate(8-minX,8-minY);
    _SignaturePainter(_strokes).paint(canvas, Size(w.toDouble(),h.toDouble()));
    final picture = recorder.endRecording();
    final img = await picture.toImage(w,h);
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose(); picture.dispose();
    if (!mounted) return;
    Navigator.pop(context, byteData?.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('İmza Çiz'),
      content: SizedBox(
        width: 340,
        height: 180,
        child: Container(
          decoration: BoxDecoration(color: const Color(0xFFFDFEFE), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade400)),
          child: GestureDetector(
            onPanStart: (d) => setState(() => _strokes.add([d.localPosition])),
            onPanUpdate: (d) => setState(() => _strokes.last.add(d.localPosition)),
            child: CustomPaint(painter: _SignaturePainter(_strokes), size: Size.infinite),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _strokes.isEmpty ? null : () => setState(() => _strokes.removeLast()), child: const Text('Geri al')),
        TextButton(onPressed: () => setState(() => _strokes.clear()), child: const Text('Temizle')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
        FilledButton(onPressed: _strokes.isEmpty ? null : _exportPng, child: const Text('Ekle')),
      ],
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<List<Offset>> strokes;
  const _SignaturePainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF102A43)..strokeWidth = 3.5..strokeCap = StrokeCap.round..style = PaintingStyle.stroke;
    for (final s in strokes) {
      if (s.isEmpty) continue;
      if (s.length == 1) {
        canvas.drawCircle(s.first, 2.0, paint..style = PaintingStyle.fill);
        paint.style = PaintingStyle.stroke;
        continue;
      }
      final p = Path()..moveTo(s.first.dx, s.first.dy);
      for (var i = 1; i < s.length; i++) {
        p.lineTo(s[i].dx, s[i].dy);
      }
      canvas.drawPath(p, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final List<_ConfettiParticle> particles;

  const _ConfettiPainter({required this.progress, required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final center = Offset(size.width / 2, size.height * 0.34);
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    final gravity = progress * progress * 140;

    for (final p in particles) {
      final dist = p.speed * Curves.easeOut.transform(progress);
      final dx = center.dx + math.cos(p.angle) * dist;
      final dy = center.dy + math.sin(p.angle) * dist + gravity;
      final paint = Paint()..color = p.color.withValues(alpha: opacity)..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(progress * p.spin);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6), const Radius.circular(2)), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => oldDelegate.progress != progress;
}

class _LoginPage extends StatelessWidget {
  final MethodChannel channel;
  final String currentName;
  final String currentEmail;

  const _LoginPage({required this.channel, required this.currentName, required this.currentEmail});

  Future<void> _signInWithGoogle(BuildContext context) async {
    try {
      final res = await channel.invokeMapMethod<String, dynamic>('selectGoogleAccount');
      final email = (res?['email'] as String?)?.trim();
      final name = (res?['name'] as String?)?.trim();
      if (email != null && email.isNotEmpty && context.mounted) {
        Navigator.pop<_AuthResult>(context, (name: (name == null || name.isEmpty) ? email.split('@').first : name, email: email, provider: 'google'));
        return;
      }
    } on PlatformException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Google hesabı alınamadı: ${e.message ?? e.code}')));
      return;
    }
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Google hesabı seçilmedi.')));
  }

  Future<void> _signInWithFacebook(BuildContext context) async {
    final approved = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(children: [Icon(Icons.facebook, color: Color(0xFF1877F2), size: 32), SizedBox(width: 8), Icon(Icons.sync_alt, size: 20), SizedBox(width: 8), Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFE53935), size: 32)]),
              const SizedBox(height: 14),
              const Text('Tospik PDF şunlara erişim istiyor:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              const Text('• Adın ve profil resmin'),
              const Text('• E-posta adresine'),
              const SizedBox(height: 18),
              SizedBox(width: double.infinity, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1877F2), padding: const EdgeInsets.symmetric(vertical: 13)), onPressed: () => Navigator.pop(ctx, true), child: const Text('Facebook Hesabıyla Devam Et'))),
              const SizedBox(height: 8),
              SizedBox(width: double.infinity, child: OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('İptal'))),
            ],
          ),
        ),
      ),
    );
    if (approved == true && context.mounted) {
      Navigator.pop<_AuthResult>(context, (name: currentName == 'Yerel Kullanıcı' ? 'Facebook Kullanıcısı' : currentName, email: currentEmail == 'cihaz-ici@tospik.app' ? 'facebook@tospik.app' : currentEmail, provider: 'facebook'));
    }
  }

  Future<void> _signInWithSso(BuildContext context) async {
    final ctrl = TextEditingController();
    final domain = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kurumsal SSO Girişi'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Kurum e-postası veya alan adı', border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE53935)), onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Devam Et')),
        ],
      ),
    );
    ctrl.dispose();
    if (domain != null && domain.isNotEmpty && context.mounted) {
      Navigator.pop<_AuthResult>(context, (name: domain.contains('@') ? domain.split('@').first : domain, email: domain.contains('@') ? domain : 'sso@$domain', provider: 'sso'));
    }
  }

  Future<void> _showRegisterPage(BuildContext context, {String initialEmail = ''}) async {
    final result = await Navigator.push<_AuthResult>(
      context,
      MaterialPageRoute(
        builder: (_) => _RegisterAccountPage(
          currentName: currentName == 'Yerel Kullanıcı' ? '' : currentName,
          currentEmail: initialEmail.isNotEmpty ? initialEmail : (currentEmail == 'cihaz-ici@tospik.app' ? '' : currentEmail),
        ),
      ),
    );
    if (result != null && context.mounted) Navigator.pop<_AuthResult>(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, actions: [IconButton(icon: const Icon(Icons.close, size: 28), onPressed: () => Navigator.pop(context))]),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.grey.shade300), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4))]),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFE53935), size: 38),
                    SizedBox(height: 2),
                    Text('TOSPIK\nPDF', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, height: 1.05, color: Colors.black87)),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              const Text('Belge yönetimini basitleştir', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
              const SizedBox(height: 28),
              _AuthProviderButton(label: 'Google', icon: Icons.g_mobiledata_rounded, iconColor: const Color(0xFF4285F4), onTap: () => _signInWithGoogle(context)),
              const SizedBox(height: 12),
              _AuthProviderButton(label: 'Facebook', icon: Icons.facebook, iconColor: const Color(0xFF1877F2), onTap: () => _signInWithFacebook(context)),
              const SizedBox(height: 12),
              _AuthProviderButton(label: 'SSO', icon: Icons.vpn_key_outlined, iconColor: Colors.black87, onTap: () => _signInWithSso(context)),
              const SizedBox(height: 26),
              TextButton(
                onPressed: () => _showRegisterPage(context),
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(fontSize: 14.5, color: Theme.of(context).textTheme.bodyMedium?.color),
                    children: const [TextSpan(text: 'Oturum aç', style: TextStyle(fontWeight: FontWeight.bold)), TextSpan(text: ' veya '), TextSpan(text: 'Kaydol', style: TextStyle(fontWeight: FontWeight.bold))],
                  ),
                ),
              ),
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}

class _RegisterAccountPage extends StatefulWidget {
  final String currentName;
  final String currentEmail;

  const _RegisterAccountPage({required this.currentName, required this.currentEmail});

  @override
  State<_RegisterAccountPage> createState() => _RegisterAccountPageState();
}

class _RegisterAccountPageState extends State<_RegisterAccountPage> {
  late final TextEditingController _nameCtrl = TextEditingController(text: widget.currentName);
  late final TextEditingController _emailCtrl = TextEditingController(text: widget.currentEmail);
  final TextEditingController _passCtrl = TextEditingController();
  final TextEditingController _pass2Ctrl = TextEditingController();
  bool _obscure1 = true;
  bool _obscure2 = true;
  bool _loginMode = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _pass2Ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lütfen e-posta adresini girin.')));
      return;
    }
    if (!_loginMode && _passCtrl.text.isNotEmpty && _pass2Ctrl.text.isNotEmpty && _passCtrl.text != _pass2Ctrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Şifreler eşleşmiyor.')));
      return;
    }
    final name = _nameCtrl.text.trim();
    Navigator.pop<_AuthResult>(context, (name: name.isEmpty ? email.split('@').first : name, email: email, provider: 'email'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        children: [
          Text(_loginMode ? 'Giriş yap' : 'Hesabını oluştur', textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 28),
          if (!_loginMode) ...[
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'İsim', border: OutlineInputBorder())),
            const SizedBox(height: 14),
          ],
          TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'E-posta', border: OutlineInputBorder())),
          const SizedBox(height: 14),
          TextField(controller: _passCtrl, obscureText: _obscure1, decoration: InputDecoration(labelText: 'Şifre', border: const OutlineInputBorder(), suffixIcon: IconButton(icon: Icon(_obscure1 ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => _obscure1 = !_obscure1)))),
          if (!_loginMode) ...[
            const SizedBox(height: 14),
            TextField(controller: _pass2Ctrl, obscureText: _obscure2, decoration: InputDecoration(labelText: 'Şifreyi tekrar', border: const OutlineInputBorder(), suffixIcon: IconButton(icon: Icon(_obscure2 ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => _obscure2 = !_obscure2)))),
          ],
          const SizedBox(height: 24),
          SizedBox(height: 50, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE53935), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))), onPressed: _submit, child: Text(_loginMode ? 'Giriş yap' : 'Kaydol', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)))),
          const SizedBox(height: 20),
          Text('Devam ettiğinde Kullanım Şart ve Koşullarımızı kabul etmiş olursun. Ayrıca, Gizlilik Politikamıza bakabilirsin.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600)),
          const SizedBox(height: 22),
          TextButton(onPressed: () => setState(() => _loginMode = !_loginMode), child: Text(_loginMode ? 'Hesabın yok mu? Kaydol' : 'Zaten hesabın var mı? Giriş yap', style: const TextStyle(fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}

class _AuthProviderButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const _AuthProviderButton({required this.label, required this.icon, required this.iconColor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)), side: BorderSide(color: Colors.grey.shade300)),
        onPressed: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 10),
            Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Theme.of(context).textTheme.bodyLarge?.color)),
          ],
        ),
      ),
    );
  }
}

class _SupportFormPage extends StatefulWidget {
  final MethodChannel channel;
  final String defaultName;
  final String defaultEmail;

  const _SupportFormPage({required this.channel, required this.defaultName, required this.defaultEmail});

  @override
  State<_SupportFormPage> createState() => _SupportFormPageState();
}

class _SupportFormPageState extends State<_SupportFormPage> {
  late final TextEditingController _nameCtrl = TextEditingController(text: widget.defaultName);
  late final TextEditingController _emailCtrl = TextEditingController(text: widget.defaultEmail);
  final TextEditingController _msgCtrl = TextEditingController();
  String _topic = 'Genel bilgi / İletişim';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendSupportMail() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final msg = _msgCtrl.text.trim();
    if (msg.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lütfen mesaj alanını doldurun.')));
      return;
    }

    final subject = 'Tospik PDF - $_topic';
    final body = 'İsim: $name\nE-posta: $email\nKonu: $_topic\n\n$msg';

    try {
      await widget.channel.invokeMethod<void>('openMailTo', {'to': 'mazlovgs@gmail.com', 'subject': subject, 'body': body});
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: 'Alıcı: mazlovgs@gmail.com\nKonu: $subject\n\n$body'));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('E-posta bilgileri mazlovgs@gmail.com için panoya kopyalandı.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final topics = const ['Genel bilgi / İletişim', 'Bize özellik tavsiye et', 'Problem bildir'];
    return Scaffold(
      appBar: AppBar(title: const Text('Yardım / İletişim')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'İsim', border: OutlineInputBorder())),
          const SizedBox(height: 14),
          TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'E-posta', border: OutlineInputBorder())),
          const SizedBox(height: 20),
          const Text('BİR KONU SEÇ...', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 6),
          for (final t in topics)
            RadioListTile<String>(contentPadding: EdgeInsets.zero, activeColor: const Color(0xFFE53935), title: Text(t), value: t, groupValue: _topic, onChanged: (v) { if (v != null) setState(() => _topic = v); }),
          const SizedBox(height: 10),
          TextField(controller: _msgCtrl, maxLines: 5, decoration: const InputDecoration(labelText: 'Mesaj', alignLabelWithHint: true, border: OutlineInputBorder())),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, height: 50, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE53935), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), onPressed: _sendSupportMail, child: const Text('Gönder', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)))),
        ],
      ),
    );
  }
}

class _SettingsSectionTitle extends StatelessWidget {
  final String text;
  const _SettingsSectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: Text(text, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFFE53935))));
  }
}

const String _tospikPrivacyText = '''
Kanunlar ve Gizlilik — Tospik PDF Gizlilik Politikası
Son revizyon: 25 Aralık 2026 Cuma

1. Bu gizlilik politikasının amacı
Tospik PDF, kullanıcıların gizliliğine saygı duyar ve hizmetlerimizi kullanırken bilgilerinizin güvende olduğundan emin olur. Gizliliğiniz ve kişisel verilerinizin güvenliği bizim önceliğimizdir.

2. Veri sorumlusu ve iletişim
E-posta: mazlovgs@gmail.com
''';

const String _tospikTermsText = '''
Kanunlar ve Gizlilik — Tospik PDF Şartlar ve Koşullar
Son revizyon: 25 Aralık 2026

1. Verilerimiz ve İletişim
Tospik PDF uygulaması, belge tarama, PDF dönüştürme, düzenleme ve OCR araçlarını sunar.
İletişim: mazlovgs@gmail.com
''';

// The reader loads one rendered page at a time; it never rewrites the PDF.
class _PdfReaderPage extends StatefulWidget {
  final String path;
  final String name;
  final MethodChannel channel;
  final VoidCallback onShare;
  final VoidCallback onSave;
  const _PdfReaderPage({required this.path, required this.name, required this.channel,
    required this.onShare, required this.onSave});

  @override
  State<_PdfReaderPage> createState() => _PdfReaderPageState();
}

class _PdfReaderPageState extends State<_PdfReaderPage> {
  int _count = 0;
  int _index = 0;
  bool _loading = true;
  bool _searching = false;
  String? _error;
  Future<Uint8List?>? _page;
  final TransformationController _zoom = TransformationController();
  List<int> _matches = [];
  String? _searchStatus;

  @override
  void initState() {
    super.initState();
    _loadInfo();
  }

  Future<void> _loadInfo() async {
    try {
      final count = await widget.channel.invokeMethod<int>('pdfReaderInfo', {'path': widget.path});
      if (!mounted) return;
      if (count == null || count < 1) throw StateError('PDF sayfası bulunamadı.');
      setState(() {
        _count = count; _loading = false; _error = null;
        _page = _loadPage(0);
      });
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = 'PDF açılamadı. Belge parolalı veya hasarlı olabilir.\n$e'; });
    }
  }

  Future<Uint8List?> _loadPage(int index, {int maxSide = 2000}) =>
    widget.channel.invokeMethod<Uint8List>('pdfReaderPage', {
      'path': widget.path, 'page': index, 'maxSide': maxSide,
    });

  void _go(int index) {
    if (index < 0 || index >= _count || index == _index) return;
    _zoom.value = Matrix4.identity();
    setState(() { _index = index; _page = _loadPage(index); });
  }

  Future<void> _jump() async {
    final ctrl = TextEditingController(text: '${_index + 1}');
    final next = await showDialog<int>(context: context, builder: (ctx) => AlertDialog(
      title: Text('Sayfaya git (1–$_count)'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, autofocus: true,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
        FilledButton(onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)), child: const Text('Git'))],
    ));
    ctrl.dispose();
    if (next != null && mounted) {
      if (next < 1 || next > _count) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Geçerli bir sayfa numarası yazın.')));
      } else {
        _go(next - 1);
      }
    }
  }

  Future<void> _search() async {
    final ctrl = TextEditingController();
    final query = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('PDF içinde ara'),
      content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(hintText: 'Sözcük veya cümle'),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim())),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Ara'))],
    ));
    ctrl.dispose();
    if (!mounted || query == null || query.isEmpty) return;
    setState(() { _searching = true; _searchStatus = null; _matches = []; });
    try {
      final matches = await widget.channel.invokeListMethod<int>('pdfReaderSearch', {
        'path': widget.path, 'query': query,
      }) ?? [];
      if (!mounted) return;
      setState(() {
        _matches = matches;
        _searchStatus = matches.isEmpty
          ? 'Sonuç bulunamadı. Görsel sayfalarda önce OCR gerekir.'
          : '${matches.length} eşleşen sayfa';
      });
      if (matches.isNotEmpty) _go(matches.first);
    } catch (e) {
      if (mounted) setState(() => _searchStatus = 'Arama yapılamadı: $e');
    } finally { if (mounted) setState(() => _searching = false); }
  }

  Future<void> _thumbnails() async {
    final selected = await showModalBottomSheet<int>(
      context: context, isScrollControlled: true,
      builder: (ctx) => SafeArea(child: SizedBox(
        height: MediaQuery.sizeOf(ctx).height * .72,
        child: Column(children: [
          const Padding(padding: EdgeInsets.all(14), child: Text('Sayfalar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          Expanded(child: GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, childAspectRatio: .68, crossAxisSpacing: 8, mainAxisSpacing: 8),
            itemCount: _count,
            itemBuilder: (_, i) => InkWell(
              key: ValueKey(i),
              onTap: () => Navigator.pop(ctx, i),
              child: _ReaderThumbnail(index: i, selected: _index == i, load: () => _loadPage(i, maxSide: 300)),
            ),
          )),
        ]),
      )),
    );
    if (selected != null && mounted) _go(selected);
  }

  @override
  void dispose() { _zoom.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.name, overflow: TextOverflow.ellipsis), actions: [
        IconButton(tooltip: 'Metin ara', onPressed: _count > 0 && !_searching ? _search : null, icon: const Icon(Icons.search)),
        PopupMenuButton<String>(onSelected: (a) {
          if (a == 'share') widget.onShare();
          if (a == 'save') widget.onSave();
        }, itemBuilder: (_) => const [
          PopupMenuItem(value: 'save', child: Text('Cihaza kaydet')),
          PopupMenuItem(value: 'share', child: Text('Paylaş')),
        ]),
      ]),
      body: Column(children: [
        if (_searching) const LinearProgressIndicator(),
        if (_searchStatus != null) Padding(padding: const EdgeInsets.all(8), child: Column(children: [
          Row(children: [
            Expanded(child: Text(_searchStatus!)),
            IconButton(tooltip: 'Aramayı kapat', onPressed: () => setState(() { _searchStatus = null; _matches = []; }),
              icon: const Icon(Icons.close)),
          ]),
          if (_matches.isNotEmpty) SizedBox(height: 40, child: ListView.separated(
            scrollDirection: Axis.horizontal, itemCount: _matches.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, i) => ChoiceChip(label: Text('Sayfa ${_matches[i] + 1}'),
              selected: _matches[i] == _index, onSelected: (_) => _go(_matches[i])),
          )),
        ])),
        Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) :
          _error != null ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Column(
            mainAxisSize: MainAxisSize.min,children:[
              Text(_error!,textAlign:TextAlign.center),
              const SizedBox(height:12),
              OutlinedButton.icon(onPressed:() async {
                try { await widget.channel.invokeMethod<void>('openFile', {'sourcePath':widget.path,'mimeType':'application/pdf'}); }
                catch(e){if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Dosya açılamadı: $e')));}
              },icon:const Icon(Icons.open_in_new),label:const Text('Başka PDF okuyucuda aç')),
            ]))) :
          ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerHighest, child: Center(
            child: FutureBuilder<Uint8List?>(
              key: ValueKey(_index), future: _page,
              builder: (_, snap) {
                if (snap.connectionState != ConnectionState.done) return const CircularProgressIndicator();
                if (snap.hasError || !snap.hasData) return const Text('Sayfa görüntülenemedi.');
                return InteractiveViewer(
                  transformationController: _zoom, minScale: 1, maxScale: 5,
                  child: SizedBox.expand(child: Image.memory(snap.data!, fit: BoxFit.contain)),
                );
              },
            ),
          )),
        ),
        if (_count > 0) SafeArea(top: false, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            IconButton(tooltip: 'Küçük önizlemeler', onPressed: _thumbnails, icon: const Icon(Icons.grid_view)),
            IconButton(tooltip: 'Önceki sayfa', onPressed: _index > 0 ? () => _go(_index - 1) : null, icon: const Icon(Icons.chevron_left)),
            TextButton(onPressed: _jump, child: Text('${_index + 1} / $_count')),
            IconButton(tooltip: 'Sonraki sayfa', onPressed: _index + 1 < _count ? () => _go(_index + 1) : null, icon: const Icon(Icons.chevron_right)),
            IconButton(tooltip: 'Yakınlaştırmayı sıfırla', onPressed: () => _zoom.value = Matrix4.identity(), icon: const Icon(Icons.fit_screen)),
          ]))),
      ]),
    );
  }
}

class _ReaderThumbnail extends StatefulWidget {
  final int index;
  final bool selected;
  final Future<Uint8List?> Function() load;
  const _ReaderThumbnail({required this.index, required this.selected, required this.load});

  @override
  State<_ReaderThumbnail> createState() => _ReaderThumbnailState();
}

class _ReaderThumbnailState extends State<_ReaderThumbnail> {
  late final Future<Uint8List?> _bytes = widget.load();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(border: Border.all(
      color: widget.selected ? Theme.of(context).colorScheme.primary : Theme.of(context).dividerColor,
      width: widget.selected ? 2 : 1), borderRadius: BorderRadius.circular(9)),
    child: Column(children: [
      Expanded(child: FutureBuilder<Uint8List?>(future: _bytes, builder: (_, snap) {
        if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        if (snap.hasError || !snap.hasData) return const Icon(Icons.picture_as_pdf_outlined);
        return Image.memory(snap.data!, fit: BoxFit.contain);
      })),
      Text('${widget.index + 1}'),
    ]),
  );
}

class _PdfEditEntry {
  final int id, index, rotation;
  final String? path;
  final String name;
  const _PdfEditEntry({required this.id, this.path, required this.name, this.index = 0, this.rotation = 0});
  bool get blank => path == null;
  _PdfEditEntry copy({int? id, int? rotation}) => _PdfEditEntry(
    id: id ?? this.id, path: path, name: name, index: index, rotation: rotation ?? this.rotation);
  Map<String, dynamic> toMap() => {'blank': blank, if (!blank) 'path': path,
    'index': index, 'rotation': rotation};
}

class _PdfPageThumb extends StatefulWidget {
  final MethodChannel channel;
  final String? path;
  final int index, rotation;
  const _PdfPageThumb({super.key, required this.channel, this.path, required this.index, this.rotation = 0});
  @override
  State<_PdfPageThumb> createState() => _PdfPageThumbState();
}

class _PdfPageThumbState extends State<_PdfPageThumb> {
  late final Future<Uint8List?> _bytes = widget.path == null
    ? Future<Uint8List?>.value(null)
    : widget.channel.invokeMethod<Uint8List>('pdfReaderPage',
      {'path': widget.path, 'page': widget.index, 'maxSide': 260});
  @override
  Widget build(BuildContext context) {
    if (widget.path == null) return const Center(child: Icon(Icons.note_add_outlined, size: 38));
    return FutureBuilder<Uint8List?>(future: _bytes, builder: (_, snap) {
      if (snap.connectionState != ConnectionState.done) {
        return const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)));
      }
      if (!snap.hasData || snap.hasError) return const Center(child: Icon(Icons.picture_as_pdf_outlined));
      return RotatedBox(quarterTurns: widget.rotation ~/ 90, child: Image.memory(snap.data!, fit: BoxFit.contain));
    });
  }
}

class _SplitPagePicker extends StatefulWidget {
  final MethodChannel channel;
  final String path;
  final int count;
  final List<int> initial;
  final bool removing;
  const _SplitPagePicker({required this.channel, required this.path, required this.count,
    required this.initial, required this.removing});
  @override
  State<_SplitPagePicker> createState() => _SplitPagePickerState();
}

class _SplitPagePickerState extends State<_SplitPagePicker> {
  late final Set<int> _selected = widget.initial.where((p) => p >= 0 && p < widget.count).toSet();
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cannotRemoveAll = widget.removing && _selected.length == widget.count;
    return Scaffold(
      appBar: AppBar(title: Text(widget.removing ? 'Silinecek sayfalar' : 'Çıkarılacak sayfalar'), actions: [
        IconButton(tooltip: 'Tümünü seç', onPressed: () => setState(() {
          _selected.addAll(List<int>.generate(widget.count, (i) => i));
        }), icon: const Icon(Icons.select_all)),
        IconButton(tooltip: 'Seçimi temizle', onPressed: () => setState(_selected.clear), icon: const Icon(Icons.deselect)),
      ]),
      body: GridView.builder(padding: const EdgeInsets.all(14), itemCount: widget.count,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3,
          childAspectRatio: .70, crossAxisSpacing: 8, mainAxisSpacing: 8),
        itemBuilder: (_, i) {
          final selected = _selected.contains(i);
          return InkWell(borderRadius: BorderRadius.circular(12), onTap: () => setState(() {
            if (!_selected.remove(i)) _selected.add(i);
          }), child: Container(padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? theme.colorScheme.primary : theme.dividerColor, width: selected ? 2 : 1),
              color: selected ? theme.colorScheme.primaryContainer : theme.colorScheme.surface),
            child: Column(children: [
              Expanded(child: _PdfPageThumb(key: ValueKey(i), channel: widget.channel, path: widget.path, index: i)),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('${i + 1}'), Icon(selected ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: theme.colorScheme.primary, size: 20),
              ]),
            ])));
        }),
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.all(14), child: Column(
        mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (cannotRemoveAll) const Text('En az bir sayfa kalmalıdır.', textAlign: TextAlign.center),
          FilledButton(onPressed: cannotRemoveAll ? null : () {
            final pages = _selected.toList()..sort();
            Navigator.pop(context, pages);
          }, child: Text('Uygula (${_selected.length}/${widget.count})')),
        ],
      ))),
    );
  }
}

class _OrganizePdfEditor extends StatefulWidget {
  final MethodChannel channel;
  final List<_PdfEditEntry> initial;
  final Future<List<_PdfEditEntry>> Function() onAddPdf;
  const _OrganizePdfEditor({required this.channel, required this.initial, required this.onAddPdf});
  @override
  State<_OrganizePdfEditor> createState() => _OrganizePdfEditorState();
}

class _OrganizePdfEditorState extends State<_OrganizePdfEditor> {
  late List<_PdfEditEntry> _entries = List.of(widget.initial);
  late int _nextId = widget.initial.fold<int>(0, (m, e) => e.id > m ? e.id : m) + 1;
  final List<List<_PdfEditEntry>> _undo = [];
  bool _adding = false;
  void _change(void Function() action) {
    setState(() {
      _undo.add(List.of(_entries));
      if (_undo.length > 20) _undo.removeAt(0);
      action();
    });
  }
  Future<void> _addPdf() async {
    if (_adding) return;
    setState(() => _adding = true);
    try {
      final result = await widget.onAddPdf();
      if (mounted && result.isNotEmpty) {
        _change(() => _entries.addAll(result.map((e) => e.copy(id: _nextId++))));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sayfaları organize et'), actions: [
        IconButton(tooltip: 'Geri al', icon: const Icon(Icons.undo),
          onPressed: _adding || _undo.isEmpty ? null : () => setState(() => _entries = _undo.removeLast())),
        IconButton(tooltip: 'Başlangıca dön', icon: const Icon(Icons.restart_alt),
          onPressed: _adding ? null : () => _change(() => _entries = List.of(widget.initial))),
      ]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 8), child: Text(
          '${_entries.length} sayfa • Sıralamak için tutamacı sürükle.',
          style: Theme.of(context).textTheme.bodyMedium)),
        Expanded(child: ReorderableListView.builder(
          buildDefaultDragHandles: false, padding: const EdgeInsets.all(10),
          itemCount: _entries.length,
          onReorder: (oldIndex, newIndex) {
            if (_adding || oldIndex == newIndex) return;
            _change(() {
              if (newIndex > oldIndex) newIndex--;
              _entries.insert(newIndex, _entries.removeAt(oldIndex));
            });
          },
          itemBuilder: (_, i) {
            final entry = _entries[i];
            return Card(key: ValueKey(entry.id), child: Padding(padding: const EdgeInsets.all(9),
              child: Row(children: [
                SizedBox(width: 58, height: 84, child: _PdfPageThumb(
                  key: ValueKey(entry.id), channel: widget.channel, path: entry.path,
                  index: entry.index, rotation: entry.rotation)),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Sayfa ${i + 1}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(entry.blank ? 'Boş A4 sayfası' : '${entry.name} • ${entry.index + 1}',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                  Wrap(spacing: 2, children: [
                    IconButton(tooltip: '90° döndür', icon: const Icon(Icons.rotate_right), iconSize: 21,
                      onPressed: _adding ? null : () => _change(() => _entries[i] = entry.copy(rotation: (entry.rotation + 90) % 360))),
                    IconButton(tooltip: 'Çoğalt', icon: const Icon(Icons.copy), iconSize: 20,
                      onPressed: _adding ? null : () => _change(() => _entries.insert(i + 1, entry.copy(id: _nextId++)))),
                    IconButton(tooltip: 'Sayfayı sil', icon: const Icon(Icons.delete_outline), iconSize: 21,
                      onPressed: _adding || _entries.length == 1 ? null : () => _change(() => _entries.removeAt(i))),
                  ]),
                ])),
                ReorderableDragStartListener(index: i, enabled: !_adding, child: const Padding(
                  padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle))),
              ])));
          },
        )),
      ]),
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.all(12), child: Column(
        mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (_adding) const LinearProgressIndicator(),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: _adding ? null : _addPdf,
              icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('PDF ekle'))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(onPressed: _adding ? null : () => _change(() {
              _entries.add(_PdfEditEntry(id: _nextId++, name: 'Boş sayfa'));
            }), icon: const Icon(Icons.note_add_outlined), label: const Text('Boş sayfa'))),
          ]),
          const SizedBox(height: 8),
          FilledButton(onPressed: _adding ? null : () => Navigator.pop(context, List<_PdfEditEntry>.of(_entries)),
            child: Text('Uygula (${_entries.length} sayfa)')),
        ],
      ))),
    );
  }
}

String? _v43Operation(String tool) {
  switch (tool) {
    case 'Sayfa Numaraları': return 'number';
    case 'Filigran': return 'watermark';
    case 'PDF Döndür': return 'rotate';
    case "PDF'yi Kırp": return 'crop';
    default: return null;
  }
}

class _PdfV43Options extends StatefulWidget {
  final MethodChannel channel;
  final String path, name, operation;
  final Map<String, dynamic> values;
  final bool busy;
  final ValueChanged<bool> onBusy;
  final Future<_ToolInput?> Function() pickImage;
  const _PdfV43Options({super.key, required this.channel, required this.path, required this.name,
    required this.operation, required this.values, required this.busy, required this.onBusy, required this.pickImage});
  @override
  State<_PdfV43Options> createState() => _PdfV43OptionsState();
}

class _PdfV43OptionsState extends State<_PdfV43Options> {
  int _index = 0, _count = 0;
  bool _working = false, _modified = false;
  String? _error;
  Uint8List? _image;
  Map<String, dynamic> get v => widget.values;
  bool get disabled => widget.busy || _working;

  @override
  void initState() {
    super.initState();
    _loadCount();
  }

  Future<void> _loadCount() async {
    try {
      final count = await widget.channel.invokeMethod<int>('pdfReaderInfo', {'path': widget.path});
      if (!mounted) return;
      setState(() => _count = count ?? 0);
      if (_count > 0) await _original();
    } catch (e) { if (mounted) setState(() => _error = 'Sayfa okunamadı: $e'); }
  }

  Future<void> _original() async {
    final page = _index;
    try {
      final data = await widget.channel.invokeMethod<Uint8List>('pdfReaderPage',
        {'path':widget.path, 'page':page,'maxSide': 800});
      if (mounted && page == _index && !_working) setState(() { _image = data; _modified = false; });
    } catch (e) { if (mounted && page == _index) setState(() => _error = 'Sayfa okunamadı: $e'); }
  }

  void _set(String key, dynamic value) => setState(() {
    v[key] = value;
    _modified = false;
    _image = null;
    _error = null;
  });

  Future<void> _preview() async {
    if (disabled || _count == 0) return;
    setState(() { _working = true; _error = null; });
    widget.onBusy(true);
    try {
      final bytes = await widget.channel.invokeMethod<Uint8List>('pdfDecorPreview', {
        ...v, 'operation': widget.operation, 'path':widget.path, 'name':widget.name, 'previewPage':_index,
      });
      if (mounted) setState(() { _image = bytes; _modified = true; });
    } catch(e) { if (mounted) setState(() { _error = e is PlatformException ? e.message : e.toString(); _modified = false; }); }
    finally {
      if (mounted) { setState(() => _working = false); widget.onBusy(false); }
    }
  }

  Future<void> _chooseImage() async {
    if (disabled) return;
    setState(() => _working = true); widget.onBusy(true);
    try {
      final file = await widget.pickImage();
      if (mounted && file != null) {
        _set('image', file.path); _set('imageName',file.name);
      }
    } catch(e) { if (mounted) setState(() => _error = e.toString()); }
    finally { if (mounted) { setState(() => _working = false); widget.onBusy(false); } }
  }

  Widget _slider(String key, String title, int initial, int min, int max, {String unit = ''}) {
    final value = (v[key] as int? ?? initial).clamp(min,max).toInt();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$title: $value$unit'),
      Slider(value: value.toDouble(), min: min.toDouble(), max: max.toDouble(), divisions: max-min,
        label:'$value$unit', onChanged: disabled ? null : (n) => _set(key,n.round())),
    ]);
  }

  Widget _positions(String fallback) {
    const rows = ['top','middle','bottom'];
    const cols = ['left','center','right'];
    const rowLabels = ['Üst','Orta','Alt'];
    const colLabels = ['sol','orta','sağ'];
    final chosen = v['position'] ?? fallback;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Konum',style: TextStyle(fontWeight: FontWeight.w600)),
      for (var y=0;y<3;y++) Row(children: [
        for(var x=0;x<3;x++) Expanded(child: Padding(padding:const EdgeInsets.all(3),child:
          ChoiceChip(label:Text('${rowLabels[y]} ${colLabels[x]}',style:const TextStyle(fontSize:11)),
            selected:chosen=='${rows[y]}_${cols[x]}',
            onSelected:disabled?null:(_)=>_set('position','${rows[y]}_${cols[x]}')))),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final number = widget.operation == 'number';
    final watermark = widget.operation == 'watermark';
    final rotate = widget.operation == 'rotate';
    final crop = widget.operation == 'crop';
    final image = v['kind']=='image';
    return Card(child: Padding(padding:const EdgeInsets.all(14),child:Column(
      crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text('Ayarlar • ${_count>0?'$_count sayfa':'PDF'}',style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold)),
        const SizedBox(height:12),
        TextFormField(key:const ValueKey('v43-range'), initialValue:v['range'] as String? ?? '',
          enabled:!disabled, onChanged:(s)=>_set('range',s),
          decoration:const InputDecoration(labelText:'Sayfa aralıkları',hintText:'1-3,5,7',helperText:'Boş bırakılırsa tüm sayfalar.',border:OutlineInputBorder())),
        const SizedBox(height:12),
        if(number)...[
          TextFormField(initialValue:'${v['start'] ?? 1}',keyboardType:TextInputType.number,
            enabled:!disabled,decoration:const InputDecoration(labelText:'Başlangıç numarası',border:OutlineInputBorder()),
            onChanged:(s)=>_set('start',int.tryParse(s)??0)),
          SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Toplam belge sayfasını göster (1 / 8)'),
            value:v['total']==true,onChanged:disabled?null:(s)=>_set('total',s)),
          _positions('bottom_center'),
          _slider('size','Yazı boyutu',14,8,36,unit:' pt'),
        ],
        if(watermark)...[
          SegmentedButton<String>(segments:const [
            ButtonSegment(value:'text',label:Text('Metin'),icon:Icon(Icons.text_fields)),
            ButtonSegment(value:'image',label:Text('Resim'),icon:Icon(Icons.image_outlined)),
          ],selected:{image?'image':'text'},onSelectionChanged:disabled?null:(s)=>_set('kind',s.first)),
          const SizedBox(height:10),
          if(image)...[
            OutlinedButton.icon(onPressed:disabled?null:_chooseImage,icon:const Icon(Icons.image),
              label:Text(v['imageName'] as String? ?? 'Filigran resmi seç')),
            _slider('imageSize','Resim boyutu',40,10,95,unit:'%'),
          ] else ...[
            TextFormField(initialValue:v['text'] as String? ?? 'TOSPİK',enabled:!disabled,maxLength:180,
              onChanged:(s)=>_set('text',s),decoration:const InputDecoration(labelText:'Filigran metni',border:OutlineInputBorder())),
            _slider('size','Yazı boyutu',40,8,120,unit:' pt'),
          ],
          _positions('middle_center'),
          _slider('opacity','Opaklık',30,5,100,unit:'%'),
          _slider('angle','Açı',35,-90,90,unit:'°'),
          SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('İçeriğin arkasına yerleştir'),
            value:v['behind']==true,onChanged:disabled?null:(s)=>_set('behind',s)),
          if(v['behind']==true) const Text('Sayfada opak bir arka plan varsa filigran görünmeyebilir.'),
        ],
        if(number || (watermark&&!image)) ...[
          const Text('Renk'),
          Wrap(spacing:8,children:[
            for(final color in [0x333333,0x000000,0x6834B6,0xC62828,0x1565C0,0x2E7D32])
              ChoiceChip(label:Container(width:22,height:22,decoration:BoxDecoration(color:Color(0xFF000000|color),shape:BoxShape.circle)),
                selected:(v['color']??0x333333)==color,onSelected:disabled?null:(_)=>_set('color',color)),
          ]),
        ],
        if(rotate) Wrap(spacing:8,children:[
          for(final degrees in [90,180,270]) ChoiceChip(label:Text('$degrees°'),
            selected:(v['degrees']??90)==degrees,onSelected:disabled?null:(_)=>_set('degrees',degrees)),
        ]),
        if(crop)...[
          _slider('left','Sol kenar',0,0,45,unit:'%'),
          _slider('top','Üst kenar',0,0,45,unit:'%'),
          _slider('right','Sağ kenar',0,0,45,unit:'%'),
          _slider('bottom','Alt kenar',0,0,45,unit:'%'),
          const Text('Kırpma sayfanın görünür alanını değiştirir. Gizlenen içerik PDF’de kalabilir; güvenli sansür değildir.'),
        ],
        const SizedBox(height:12),
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          IconButton(tooltip:'Önceki sayfa',onPressed:disabled||_index<=0?null:(){setState((){_index--;_image=null;_modified=false;});_original();},icon:const Icon(Icons.chevron_left)),
          Text('Sayfa ${_count==0?0:_index+1} / $_count'),
          IconButton(tooltip:'Sonraki sayfa',onPressed:disabled||_index>=_count-1?null:(){setState((){_index++;_image=null;_modified=false;});_original();},icon:const Icon(Icons.chevron_right)),
        ]),
        if(_working) const LinearProgressIndicator(),
        if(_image!=null) Container(height:280,color:Theme.of(context).colorScheme.surfaceContainerHighest,
          child:Image.memory(_image!,fit:BoxFit.contain)),
        if(_image!=null) Text(_modified?'PDF çıktı önizlemesi':'Kaynak sayfa',textAlign:TextAlign.center),
        OutlinedButton.icon(onPressed:disabled||_count==0?null:_preview,icon:const Icon(Icons.visibility_outlined),
          label:const Text('Önizlemeyi oluştur')),
        if(_error!=null) Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
      ],
    )));
  }
}

String? _v44Operation(String tool) {
  switch(tool) {
    case 'PDF İmzala': return 'sign';
    case "PDF'yi Düzenle": return 'edit';
    case "PDF'yi Koru": return 'protect';
    case 'PDF Kilidini Aç': return 'unlock';
    case "PDF'yi Onar": return 'repair';
    default: return null;
  }
}

class _PdfV44Options extends StatefulWidget {
  final MethodChannel channel;
  final String path,name,operation;
  final Map<String,dynamic> values;
  final bool busy;
  final ValueChanged<bool> onBusy;
  const _PdfV44Options({super.key,required this.channel,required this.path,required this.name,
    required this.operation,required this.values,required this.busy,required this.onBusy});
  @override
  State<_PdfV44Options> createState()=>_PdfV44OptionsState();
}

class _PdfV44OptionsState extends State<_PdfV44Options> {
  int _count=0,_index=0;
  bool _working=false,_previewed=false,_showPassword=false;
  String? _error,_signature;
  Uint8List? _image;
  Map<String,dynamic> get v=>widget.values;
  bool get disabled=>widget.busy||_working;
  bool get _sign=>widget.operation=='sign';
  List<Map<String,dynamic>> get _placements =>
    (v['placements'] ??= <Map<String,dynamic>>[]) as List<Map<String,dynamic>>;

  @override
  void initState(){
    super.initState();
    if(_sign||widget.operation=='edit') _load();
  }
  Future<void> _load() async {
    try{
      final count=await widget.channel.invokeMethod<int>('pdfReaderInfo',{'path':widget.path});
      if(!mounted)return;
      setState(()=>_count=count??0);
      if(_count>0)await _original();
    }catch(e){if(mounted)setState(()=>_error=e.toString());}
  }
  Future<void> _original()async{
    final index=_index;
    try{
      final bytes=await widget.channel.invokeMethod<Uint8List>('pdfReaderPage',{'path':widget.path,'page':index,'maxSide':900});
      if(mounted&&index==_index&&!_working)setState((){_image=bytes;_previewed=false;});
    }catch(e){if(mounted&&index==_index)setState(()=>_error=e.toString());}
  }
  void _update(String key,dynamic value)=>setState((){v[key]=value;_previewed=false;_error=null;_image=null;});
  void _page(int i){
    setState((){_index=i;v['page']=i;_previewed=false;_image=null;_error=null;});
    _original();
  }
  Future<void> _draw() async {
    final png=await showDialog<Uint8List>(context:context,builder:(_)=>const _SignaturePadDialog());
    if(png==null||png.isEmpty||!mounted)return;
    setState(()=>_working=true);widget.onBusy(true);
    try {
      final path=await widget.channel.invokeMethod<String>('saveSignaturePng',{'bytes':png});
      if(mounted)setState((){_signature=path;_error=null;});
    }catch(e){if(mounted)setState(()=>_error=e.toString());}
    finally{if(mounted){setState(()=>_working=false);widget.onBusy(false);}}
  }
  void _add(){
    if(_signature==null||_count==0)return;
    setState((){
      _placements.add({'page':_index,'image':_signature,'x':v['x']??75,'y':v['y']??85,'width':v['width']??28});
      _image=null;_previewed=false;_error=null;
    });
  }
  Future<void> _preview() async{
    if(disabled||_count==0)return;
    setState((){_working=true;_error=null;});widget.onBusy(true);
    try{
      final bytes=await widget.channel.invokeMethod<Uint8List>('editPdfV44Preview',{
        ...v,'path':widget.path,'name':widget.name,'operation':widget.operation,'previewPage':_index,
      });
      if(mounted)setState((){_image=bytes;_previewed=true;});
    }catch(e){if(mounted)setState((){_error=e is PlatformException?e.message:e.toString();_previewed=false;});}
    finally{if(mounted){setState(()=>_working=false);widget.onBusy(false);}}
  }
  Widget _slider(String key,String label,int defaultValue,int min,int max,{String unit='%'}) {
    final value=(v[key] as int? ?? defaultValue).clamp(min,max).toInt();
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('$label: $value$unit'),
      Slider(value:value.toDouble(),min:min.toDouble(),max:max.toDouble(),divisions:max-min,
        onChanged:disabled?null:(n)=>_update(key,n.round())),
    ]);
  }
  Widget _field(String key,String label,{bool secret=false,int lines=1,int? maxLength}) => TextFormField(
    key:ValueKey(key),initialValue:v[key] as String? ?? '',obscureText:secret&&!_showPassword,
    enableSuggestions:!secret,autocorrect:!secret,maxLines:lines,maxLength:maxLength,enabled:!disabled,
    decoration:InputDecoration(labelText:label,border:const OutlineInputBorder()),
    onChanged:(s)=>_update(key,s),
  );

  @override
  Widget build(BuildContext context){
    final protect=widget.operation=='protect',unlock=widget.operation=='unlock',repair=widget.operation=='repair';
    final edit=widget.operation=='edit',replace=v['mode']=='replace';
    return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(protect||unlock)...[
        Text(protect?'PDF’yi parola ile koru':'Belge sahibi parolası',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
        const SizedBox(height:12),_field('password',protect?'Yeni parola (en az 8 karakter)':'Belge sahibi parolası',secret:true),
        if(protect)...[const SizedBox(height:10),_field('confirmation','Parolayı tekrar gir',secret:true)],
        SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Parolayı göster'),value:_showPassword,onChanged:disabled?null:(s)=>setState(()=>_showPassword=s)),
        Text(protect?'AES-256 ile açılış parolası uygulanır. Parolanı güvenli bir yerde sakla; geri alınamaz.':'Yalnızca doğru belge sahibi parolasıyla kilit kaldırılır. Parola kırma yapılmaz.'),
        const Text('Parola yalnızca bu işlem için kullanılır.'),
      ] else if(repair)...[
        const Text('PDF yeniden oluşturma',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold)),
        const SizedBox(height:8),
        const Text('Okunabilen PDF nesneleri ve çapraz başvuru tablosu yeniden kaydedilir. Çıktı tekrar açılır ve sayfa içerikleri kontrol edilir. Ağır hasarlı veya eksik belgeler kurtarılamayabilir. Orijinal dosya korunur.'),
      ] else ...[
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          IconButton(tooltip:'Önceki sayfa',onPressed:disabled||_index<=0?null:()=>_page(_index-1),icon:const Icon(Icons.chevron_left)),
          Text('Sayfa ${_count==0?0:_index+1} / $_count',style:const TextStyle(fontWeight:FontWeight.w600)),
          IconButton(tooltip:'Sonraki sayfa',onPressed:disabled||_index>=_count-1?null:()=>_page(_index+1),icon:const Icon(Icons.chevron_right)),
        ]),
        if(_image!=null) Container(height:280,color:Theme.of(context).colorScheme.surfaceContainerHighest,child:Image.memory(_image!,fit:BoxFit.contain)),
        if(_image!=null) Text(_previewed?'PDF çıktı önizlemesi':'Kaynak sayfa',textAlign:TextAlign.center),
        if(_sign)...[
          const SizedBox(height:8),
          const Text('El yazısı imza görselidir; sertifikalı dijital imza değildir.'),
          OutlinedButton.icon(onPressed:disabled?null:_draw,icon:const Icon(Icons.gesture),label:Text(_signature==null?'İmza çiz':'Yeni imza çiz')),
          if(_signature!=null) SizedBox(height:70,child:Image.file(File(_signature!),fit:BoxFit.contain)),
          _slider('x','Yatay konum',75,0,100),
          _slider('y','Dikey konum',85,0,100),
          _slider('width','İmza genişliği',28,5,90),
          FilledButton.tonalIcon(onPressed:disabled||_signature==null||_count==0?null:_add,icon:const Icon(Icons.add),label:const Text('Bu sayfaya imza ekle')),
          const SizedBox(height:8),
          Text('${_placements.length} yerleştirilen imza',style:const TextStyle(fontWeight:FontWeight.w600)),
          for(var i=0;i<_placements.length;i++)
            ListTile(dense:true,contentPadding:EdgeInsets.zero,leading:const Icon(Icons.gesture),
              title:Text('Sayfa ${(_placements[i]['page'] as int)+1}'),
              subtitle:Text('Konum: ${_placements[i]['x']}%, ${_placements[i]['y']}% • Genişlik: ${_placements[i]['width']}%'),
              onTap:disabled?null:()=>_page(_placements[i]['page'] as int),
              trailing:IconButton(tooltip:'İmzayı kaldır',onPressed:disabled?null:()=>setState((){_placements.removeAt(i);_image=null;_previewed=false;}),icon:const Icon(Icons.delete_outline))),
        ],
        if(edit)...[
          const SizedBox(height:12),
          SegmentedButton<String>(segments:const [
            ButtonSegment(value:'add',label:Text('Metin ekle')),
            ButtonSegment(value:'replace',label:Text('Metni değiştir')),
          ],selected:{replace?'replace':'add'},onSelectionChanged:disabled?null:(s)=>_update('mode',s.first)),
          const SizedBox(height:12),
          if(replace)...[
            _field('find','Mevcut tam metin (tek parça)',maxLength:300),
            const SizedBox(height:8),_field('replacement','Yeni metin (boşsa sil)',maxLength:300),
            const Text('Yalnızca tek, benzersiz ve desteklenen yazı tipiyle yazılmış metin parçaları değiştirilebilir. Yeni metin eski alandan geniş olamaz. Taranmış, parçalı veya özel fontlu PDF desteklenmeyebilir.'),
          ]else...[
            _field('text','Eklenecek metin',lines:3,maxLength:4000),
            _slider('x','Soldan konum',10,0,95),
            _slider('y','Üstten konum',10,0,95),
            _slider('size','Yazı boyutu',14,8,72,unit:' pt'),
            const Text('Renk'),
            Wrap(spacing:8,children:[
              for(final c in [0x000000,0x333333,0x6834B6,0xC62828,0x1565C0,0x2E7D32])
                ChoiceChip(label:Container(width:22,height:22,decoration:BoxDecoration(color:Color(0xFF000000|c),shape:BoxShape.circle)),
                  selected:(v['color']??0x000000)==c,onSelected:disabled?null:(_)=>_update('color',c)),
            ]),
          ],
        ],
        if(_working)const LinearProgressIndicator(),
        OutlinedButton.icon(onPressed:disabled||_count==0?null:_preview,icon:const Icon(Icons.visibility_outlined),label:const Text('Önizlemeyi oluştur')),
        if(_error!=null)Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
      ],
    ])));
  }
}

const Map<String,String> _v45Scripts = {
  'latin':'Latin — Türkçe, İngilizce, Almanca, Fransızca…',
  'zh':'Çince',
  'ja':'Japonca',
  'ko':'Korece',
  'hi':'Devanagari — Hintçe, Marathi, Nepalce…',
};
String _v45Script(Set<String> langs) {
  for(final script in ['latin','zh','ja','ko','hi']) {
    if(langs.contains(script)) return script;
  }
  if(langs.contains('zh_tw'))return 'zh';
  return 'latin';
}
String? _v45Operation(String tool) {
  switch(tool){
    case 'OCR PDF': return 'ocr';
    case 'TXT Dışa Aktar': return 'txt';
    case 'PDF -> PDF/A': return 'pdfa';
    case 'PDF Oluştur': return 'create';
    case 'Metinden DOCX': return 'docx';
    default:return null;
  }
}

class _DocumentV45Options extends StatefulWidget {
  final String operation,defaultScript;
  final Map<String,dynamic> values;
  final bool busy;
  const _DocumentV45Options({super.key,required this.operation,required this.values,required this.busy,required this.defaultScript});
  @override
  State<_DocumentV45Options> createState()=>_DocumentV45OptionsState();
}
class _DocumentV45OptionsState extends State<_DocumentV45Options>{
  Map<String,dynamic> get v=>widget.values;
  void _set(String key,dynamic value)=>setState(()=>v[key]=value);
  Widget _slider(String key,String label,int def,int min,int max,{String unit=''}) {
    final value=(v[key] as int? ?? def).clamp(min,max).toInt();
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('$label: $value$unit'),
      Slider(value:value.toDouble(),min:min.toDouble(),max:max.toDouble(),divisions:max-min,
        onChanged:widget.busy?null:(n)=>_set(key,n.round())),
    ]);
  }
  Widget _toggle(String key,String title,{bool def=false})=>SwitchListTile(contentPadding:EdgeInsets.zero,
    title:Text(title),value:v[key] as bool? ?? def,onChanged:widget.busy?null:(n)=>_set(key,n));
  Widget _quality()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('Görüntü işleme çözünürlüğü',style:TextStyle(fontWeight:FontWeight.w600)),
    Wrap(spacing:8,children:[
      for(final entry in [(150,'Hızlı'),(220,'Dengeli'),(300,'Ayrıntılı')])
        ChoiceChip(label:Text(entry.$2),selected:(v['dpi']??220)==entry.$1,onSelected:widget.busy?null:(_)=>_set('dpi',entry.$1)),
    ]),
  ]);
  @override
  Widget build(BuildContext context){
    final op=widget.operation;
    final create=op=='create'||op=='docx';
    final txt=op=='txt';
    return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(create?'Belge biçimi':op=='pdfa'?'Arşiv PDF ayarları':'Metin algılama ayarları',
        style:const TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
      const SizedBox(height:12),
      if(create)...[
        const Text('Kağıt boyutu'),
        Wrap(spacing:8,children:[
          for(final size in ['A4','A5','Letter'])
            ChoiceChip(label:Text(size),selected:(v['paper']??'A4')==size,onSelected:widget.busy?null:(_)=>_set('paper',size)),
        ]),
        _toggle('landscape','Yatay sayfa'),
        _slider('margin','Kenar boşluğu',36,18,72,unit:' pt'),
        _slider('size','Yazı boyutu',14,8,32,unit:' pt'),
        _slider('spacing','Satır aralığı',130,100,200,unit:'%'),
        const Text('Hizalama'),
        Wrap(spacing:8,children:[
          for(final entry in [('left','Sol'),('center','Orta'),('right','Sağ')])
            ChoiceChip(label:Text(entry.$2), selected:(v['align']??'left')==entry.$1,onSelected:widget.busy?null:(_)=>_set('align',entry.$1)),
        ]),
        const Text('Yazı rengi'),
        Wrap(spacing:8,children:[
          for(final c in [0x222222,0x000000,0x673AB7,0xC62828,0x1565C0,0x2E7D32])
            ChoiceChip(label:Container(width:22,height:22,decoration:BoxDecoration(color:Color(0xFF000000|c),shape:BoxShape.circle)),
              selected:(v['color']??0x222222)==c,onSelected:widget.busy?null:(_)=>_set('color',c)),
        ]),
        _toggle('bold','Kalın metin'),
        _toggle('numbers','Sayfa numarası ekle'),
        Text(op=='docx'?'Word belgesi düzenlenebilir metin olarak oluşturulur.':'Metin sayfaları ve seçilen fotoğraflar tek PDF’de; büyük metinler otomatik sayfalara bölünür.'),
      ]else if(op=='pdfa')...[
        const Text('PDF/A-2b adayı — sRGB renk profili ve arşiv meta verisi eklenir. Sayfalar görsel tabanlı yeniden oluşturulur; etkileşimli öğeler korunmaz. Standart uygunluğu harici doğrulayıcı ile kontrol edilmelidir.'),
        const SizedBox(height:12),_quality(),
        _toggle('searchable','Latin OCR ile aranabilir metin ekle'),
      ]else...[
        if(txt)...[
          const Text('OCR modeli'),
          DropdownButtonFormField<String>(value:v['script'] as String? ?? widget.defaultScript,
            isExpanded:true,items:[for(final entry in _v45Scripts.entries)DropdownMenuItem(value:entry.key,child:Text(entry.value,overflow:TextOverflow.ellipsis))],
            onChanged:widget.busy?null:(value){if(value!=null)_set('script',value);}),
          const SizedBox(height:10),
          const Text('Metin kaynağı'),
          for(final entry in [('auto','Mevcut metin + taranan sayfalarda OCR'),('native','Yalnızca mevcut PDF metni'),('force','Tüm seçili sayfalarda OCR')])
            RadioListTile<String>(contentPadding:EdgeInsets.zero,title:Text(entry.$2),value:entry.$1,
              groupValue:v['mode'] as String? ?? 'auto',onChanged:widget.busy?null:(s)=>_set('mode',s)),
          _toggle('headers','Sayfa başlıkları ekle',def:true),
          const Text('Çevrimdışı modeller tek alfabe ailesi seçer; Arapça, Rusça gibi diğer alfabeler OCR kapsamında değildir. Mevcut PDF metni varsa yine dışa aktarılabilir.'),
        ]else const Text('Latin OCR — Türkçe, Almanca, İngilizce ve diğer Latin alfabeli diller. Metni olmayan sayfalara görünmez aranabilir metin katmanı eklenir. Mevcut PDF metni ve görsel içerik korunur. Diğer OCR alfabeleri TXT aracında kullanılabilir.'),
        const SizedBox(height:12),
        TextFormField(initialValue:v['range'] as String? ?? '',enabled:!widget.busy,
          decoration:const InputDecoration(labelText:'Sayfa aralığı',hintText:'1-3,5',helperText:'Boş bırakılırsa tüm sayfalar.',border:OutlineInputBorder()),
          onChanged:(s)=>_set('range',s)),
        const SizedBox(height:12),_quality(),
        const Text('Karışık sayfalarda mevcut metin varsa otomatik OCR atlanır; tüm sayfayı yeniden okumak için TXT aracındaki OCR seçeneğini kullan.'),
      ],
    ])));
  }
}
