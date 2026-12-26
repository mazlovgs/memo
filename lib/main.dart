import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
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

  int currentTab = 3;
  String selectedTool = 'PDF -> Word';
  String toolCategory = 'Tümü';
  String searchQuery = '';
  int rotateDegrees = 90;
  int imageQuality = 75;
  String compressLevel = 'medium';
  String splitRange = '1-2';
  String pageNumberPosition = 'bottom_center';
  String watermarkText = 'TOSPİK';
  String createPdfTitle = 'Tospik Belge';
  String createPdfBody = '';
  String? signaturePngPath;
  String? lastOcrText;
  String filesFilter = 'Tümü';
  bool gridViewFiles = false;

  bool isSignedIn = false;
  String authProvider = 'none';
  String profileName = 'Yerel Kullanıcı';
  String profileEmail = 'cihaz-ici@tospik.app';
  bool askBeforeMobileData = true;
  String selectedAppLang = 'tr';
  Set<String> selectedOcrLangs = {'tr', 'en'};
  Set<String> downloadedOcrLangs = {'tr', 'en'};
  String selectedPlan = 'annual';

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
  final TextEditingController _watermarkController = TextEditingController(text: 'TOSPİK');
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

  bool isBusy = false;
  bool showProcessing = false;
  bool showCompleted = false;
  double progress = 0.0;
  String processingStage = 'Hazırlanıyor...';
  String statusMessage = 'Bir araç seç, dosya al veya canlı kamerayla tara.';
  Timer? _progressTimer;

  late final AnimationController _confettiController;
  late final List<_ConfettiParticle> _particles;

  static const Set<String> _extraToolIds = {"OCR PDF","PDF -> PowerPoint","PDF -> Excel","PowerPoint -> PDF","Excel -> PDF","PDF'yi Düzenle","PDF Kilidini Aç","PDF'yi Koru","PDF Organize Et","PDF'yi Onar","PDF -> PDF/A","PDF'yi Kırp","JPG'e Dönüştür","JPG'den Dönüştür","Resmi Boyutlandır","Metinden DOCX"};
  static const Set<String> _extraImages = {"JPG'e Dönüştür", "JPG'den Dönüştür", "Resmi Boyutlandır"};
  final Map<String, String> _extraValues = {};
  bool _keepImageAspect = true;
  int _passwordRevision = 0;
  String _extraFormat = 'PNG';
  bool get _multiPick => {'PDF Birleştir', 'Resim Sıkıştır', 'PDF Oluştur', 'JPG -> PDF'}.contains(selectedTool) || _extraImages.contains(selectedTool);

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
          selectedOcrLangs = langs.toSet();
          downloadedOcrLangs = {...downloadedOcrLangs, ...langs};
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
    _watermarkController.dispose();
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

  void _registerOutputs(
    List<String> paths,
    String tool, {
    List<String> pagePreviewPaths = const [],
    bool isImageScan = false,
    String? customName,
  }) {
    final now = DateTime.now();
    final added = paths
        .map(
          (p) => ProcessedItem(
            path: p,
            name: customName ?? _fileNameFromPath(p),
            tool: tool,
            mimeType: _mimeForPath(p),
            createdAt: now,
            pagePreviewPaths: pagePreviewPaths,
            isImageScan: isImageScan,
          ),
        )
        .toList();
    setState(() {
      outputPaths = paths;
      processedItems = [...added, ...processedItems];
    });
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
        _registerOutputs(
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
        _registerOutputs(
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
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => _ScanDocumentDetailPage(
          item: item,
          channel: _channel,
          onOpenFile: () => openItem(item),
          onShareFile: () => sharePaths([item.path]),
          onSaveFile: () => savePaths([item.path]),
          onAddPageFromCamera: openLiveCameraScanner,
          onRenamed: (newPath, newName) {
            setState(() {
              final idx = processedItems.indexOf(item);
              if (idx != -1) {
                processedItems[idx] = ProcessedItem(
                  path: newPath,
                  name: newName,
                  tool: item.tool,
                  mimeType: item.mimeType,
                  createdAt: item.createdAt,
                  pagePreviewPaths: item.pagePreviewPaths,
                  isImageScan: item.isImageScan,
                );
              }
            });
          },
        ),
      ),
    );
  }

  Future<void> openSignaturePad() async {
    final pngBytes = await showDialog<Uint8List>(
      context: context,
      builder: (_) => const _SignaturePadDialog(),
    );
    if (pngBytes == null || pngBytes.isEmpty || !mounted) return;
    setState(() => isBusy = true);
    try {
      final path =
          await _channel.invokeMethod<String>('saveSignaturePng', {'bytes': pngBytes});
      if (!mounted) return;
      setState(() {
        signaturePngPath = path;
        isBusy = false;
        statusMessage = 'İmza kaydedildi. Şimdi PDF seçip imzalayabilirsin.';
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = 'İmza kaydedilemedi: ${e.message ?? e.code}';
      });
    }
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

  Future<void> pickFileNative() async {
    if (isBusy) return;
    setState(() => isBusy = true);
    try {
      final allowMultiple = _multiPick;
      final uris = await _channel.invokeListMethod<String>(
        'pickFiles',
        {
          'mimeType':
              selectedTool == 'PDF Oluştur' ? 'image/*' : _mimeForTool(selectedTool),
          'allowMultiple': allowMultiple,
        },
      );
      if (!mounted) return;
      final list = (uris ?? const <String>[]).where((u) => u.isNotEmpty).toList();
      if (list.isEmpty) {
        setState(() {
          isBusy = false;
          statusMessage = 'Dosya seçimi iptal edildi.';
        });
        return;
      }

      final meta = await _channel.invokeMapMethod<String, dynamic>(
        'getFileMeta',
        {'uri': list.first},
      );
      if (!mounted) return;

      final name = meta?['name'] as String? ?? 'dosya';
      final size = (meta?['size'] as num?)?.toInt();
      final cache = meta?['cachedPath'] as String?;

      setState(() {
        selectedUris = list;
        selectedName = name;
        selectedSize = size;
        cachedPath = cache;
        outputPaths = [];
        isBusy = false;
        statusMessage = allowMultiple
            ? '${list.length} dosya seçildi (ilki: $name).'
            : 'Seçildi: $name (${_formatSize(size)})\nÖnbellek hazır.';
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = 'Dosya seçici hatası: ${e.message ?? e.code}';
      });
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
    switch (selectedTool) {
      case 'PDF Kilidini Aç':
      case "PDF'yi Koru":
        children.add(_extraField('password', selectedTool == 'PDF Kilidini Aç' ? 'Belge sahibi parolası' : 'Yeni parola', secret: true));
        children.add(const Text('Parola yalnızca bu işlem için kullanılır.'));
        break;
      case 'PDF Organize Et':
        children.add(_extraField('order', 'Yeni sayfa sırası (ör. 3,1,2)'));
        children.add(const Text('Sıralamak istediğin sayfa numaralarını yaz. Yazmadığın sayfalar yeni PDF’ye alınmaz.'));
        break;
      case "PDF'yi Kırp":
        children.addAll([
          const Text('Her kenardan kırpılacak yüzde (0–45).'),
          _extraField('left','Sol %', initial: '5', number: true),
          _extraField('top','Üst %', initial: '5', number: true),
          _extraField('right','Sağ %', initial: '5', number: true),
          _extraField('bottom','Alt %', initial: '5', number: true),
        ]);
        break;
      case "PDF'yi Düzenle":
        children.addAll([
          const Text('Mevcut içeriği değiştirmeden sayfaya yeni metin ekler.'),
          _extraField('page','Sayfa', initial:'1', number:true),
          _extraField('text','Eklenecek metin', lines:3),
          _extraField('x','Soldan konum %', initial:'10', number:true),
          _extraField('y','Üstten konum %', initial:'10', number:true),
          _extraField('fontSize','Yazı boyutu (8–72)', initial:'14', number:true),
        ]);
        break;
      case 'Resmi Boyutlandır':
        children.addAll([
          _extraField('width','Genişlik (px)',initial:'1200',number:true),
          _extraField('height','Yükseklik (px)',initial:'1600',number:true),
          SwitchListTile(title:const Text('En-boy oranını koru'), value:_keepImageAspect,
            onChanged:isBusy?null:(v)=>setState(()=>_keepImageAspect=v)),
          const Text('En fazla 4096 px. Oranı korursan resim belirlenen alana sığdırılır.'),
        ]);
        break;
      case "JPG'e Dönüştür":
        children.add(const Text('En büyük kenar 4096 pikseli aşarsa görüntü orantılı küçültülür.'));
        break;
      case "JPG'den Dönüştür":
        children.add(const Text('En büyük kenar en fazla 4096 piksel.'));
        children.add(Wrap(spacing:8,children:[
          for(final f in ['PNG','WEBP']) ChoiceChip(label:Text(f),selected:_extraFormat==f,onSelected:isBusy?null:(_)=>setState(()=>_extraFormat=f)),
        ]));
        break;
      case 'OCR PDF':
        children.add(const Text('Taramaları okunabilir, aranabilir PDF’ye dönüştürür. Latin alfabeli metinlerde yerel OCR kullanır.'));
        break;
      case 'PDF -> PowerPoint':
        children.add(const Text('Her PDF sayfası yeni bir görsel slayt olur. Metin düzenlenebilir değildir.'));
        break;
      case 'PDF -> Excel':
        children.add(const Text('Okunabilir metinleri hücrelere aktarır; taramalarda OCR kullanılır. Karmaşık tablo düzenini doğrulayın.'));
        break;
      case 'PowerPoint -> PDF':
      case 'Excel -> PDF':
        children.add(const Text('Temel Office içeriği dönüştürülür. Karmaşık şekil, grafik ve özgün biçimlendirme korunmayabilir.'));
        break;
      case 'PDF -> PDF/A':
        children.add(const Text('Görsel PDF/A-2b adayı üretir. Arşiv standardı uygunluğu harici doğrulayıcı ile kontrol edilmelidir.'));
        break;
      case "PDF'yi Onar":
        children.add(const Text('Okunabilen PDF verilerini yeniden kaydeder. Ağır hasarlı veya eksik belgeler kurtarılamayabilir.'));
        break;
    }
    if(children.isEmpty) return const SizedBox.shrink();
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
      'format':_extraFormat,'keepAspect':_keepImageAspect,
    };
    for(final e in _extraValues.entries){
      if (['left','top','right','bottom','page','x','y','fontSize','width','height'].contains(e.key)){
        final n=int.tryParse(e.value);
        if(n==null){setState(()=>statusMessage='Sayısal alanları kontrol edin.');return;}
        args[e.key]=n;
      } else {args[e.key]=e.value;}
    }
    setState(() {isBusy=true;outputPaths=[];});
    _startProgressSimulation(tool);
    try {
      final paths = await _channel.invokeListMethod<String>('runExtraTool',args);
      if(!mounted)return;
      if(paths==null||paths.isEmpty)throw PlatformException(code:'EMPTY_OUTPUT',message:'Çıktı dosyası oluşmadı.');
      _registerOutputs(paths,tool);
      filesFilter=processedItems.first.ext;
      statusMessage='${paths.length} dosya hazır.';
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

  Future<void> startFlow() async {
    if (isBusy) return;
    if (_extraToolIds.contains(selectedTool)) {
      await _runExtraTool();
      return;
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
      if (selectedTool == 'PDF İmzala' &&
          (signaturePngPath == null || signaturePngPath!.isEmpty)) {
        setState(() => statusMessage = 'Önce "İmza Çiz" ile imzanı oluştur.');
        return;
      }
      final needsCache = selectedTool == 'PDF -> JPG' ||
          selectedTool == 'PDF -> Word' ||
          selectedTool == 'Word -> PDF' ||
          selectedTool == 'PDF Döndür' ||
          selectedTool == 'PDF Ayır' ||
          selectedTool == 'PDF Sıkıştır' ||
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

    setState(() => isBusy = true);
    _startProgressSimulation(selectedTool);

    try {
      if (selectedTool == 'JPG -> PDF') {
        final outPath =
            await _channel.invokeMethod<String>('imagesToPdf', {'uris': selectedUris});
        _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'PDF oluşturuldu:\n$outPath';
      } else if (selectedTool == 'PDF Oluştur') {
        final outPath = await _channel.invokeMethod<String>('createPdfFromContent', {
          'title': createPdfTitle.trim().isEmpty ? 'Tospik Belge' : createPdfTitle.trim(),
          'body': createPdfBody,
          'uris': selectedUris,
        });
        _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'Yeni PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF -> JPG') {
        final paths =
            await _channel.invokeListMethod<String>('pdfToJpg', {'cachedPath': cachedPath});
        _registerOutputs(paths ?? const <String>[], selectedTool);
        filesFilter = 'JPG';
        statusMessage = '${outputPaths.length} sayfa JPG üretildi.';
      } else if (selectedTool == 'PDF Birleştir') {
        final outPath =
            await _channel.invokeMethod<String>('mergePdfs', {'uris': selectedUris});
        _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'Birleşik PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF Ayır') {
        final outPath = await _channel.invokeMethod<String>('splitPdf', {
          'cachedPath': cachedPath,
          'range': splitRange.trim().isEmpty ? '1' : splitRange.trim(),
        });
        _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'Ayrılmış PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF Sıkıştır') {
        final res = await _channel.invokeMapMethod<String, dynamic>('compressPdf', {
          'cachedPath': cachedPath,
          'level': compressLevel,
        });
        final outPath = res?['path'] as String?;
        final origBytes = (res?['origBytes'] as num?)?.toInt();
        final newBytes = (res?['newBytes'] as num?)?.toInt();
        _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'Sıkıştırıldı: ${_formatSize(origBytes)} -> ${_formatSize(newBytes)}';
      } else if (selectedTool == 'Sayfa Numaraları') {
        final outPath = await _channel.invokeMethod<String>('addPageNumbers', {
          'cachedPath': cachedPath,
          'position': pageNumberPosition,
        });
        _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'Numaralandırılmış PDF hazır:\n$outPath';
      } else if (selectedTool == 'Filigran') {
        final outPath = await _channel.invokeMethod<String>('addWatermark', {
          'cachedPath': cachedPath,
          'text': watermarkText.trim().isEmpty ? 'TOSPİK' : watermarkText.trim(),
        });
        _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'Filigranlı PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF İmzala') {
        final outPath = await _channel.invokeMethod<String>('signPdf', {
          'cachedPath': cachedPath,
          'signaturePath': signaturePngPath,
        });
        _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'İmzalı PDF hazır:\n$outPath';
      } else if (selectedTool == 'OCR PDF') {
        final res = await _channel.invokeMapMethod<String, dynamic>('ocrPdfExtract', {
          'cachedPath': cachedPath,
          'sourceName': selectedName ?? 'belge.pdf',
          'languages': selectedOcrLangs.toList(),
        });
        final txtPath = res?['txtPath'] as String?;
        final text = res?['text'] as String? ?? '';
        lastOcrText = text;
        _registerOutputs(txtPath == null || txtPath.isEmpty ? [] : [txtPath], selectedTool);
        filesFilter = 'TXT';
        statusMessage = 'OCR tamamlandı (${text.length} karakter).';
      } else if (selectedTool == 'PDF -> Word') {
        final outPath = await _channel.invokeMethod<String>('pdfToDocx', {
          'cachedPath': cachedPath,
          'sourceName': selectedName ?? 'belge.pdf',
        });
        _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'DOCX';
        statusMessage = 'DOCX hazır:\n$outPath';
      } else if (selectedTool == 'Word -> PDF') {
        final outPath = await _channel.invokeMethod<String>('docxToPdf', {
          'cachedPath': cachedPath,
          'sourceName': selectedName ?? 'belge.docx',
        });
        _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF Döndür') {
        final outPath = await _channel.invokeMethod<String>('rotatePdf', {
          'cachedPath': cachedPath,
          'degrees': rotateDegrees,
        });
        _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = '$rotateDegrees° döndürülmüş PDF hazır:\n$outPath';
      } else if (selectedTool == 'TXT Dışa Aktar') {
        final outPath = await _channel.invokeMethod<String>('exportPdfToTxt', {
          'cachedPath': cachedPath,
          'sourceName': selectedName ?? 'belge.pdf',
        });
        _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'TXT';
        statusMessage = 'TXT hazır:\n$outPath';
      } else if (selectedTool == 'Resim Sıkıştır') {
        final paths = await _channel.invokeListMethod<String>('compressImages', {
          'uris': selectedUris,
          'quality': imageQuality,
        });
        _registerOutputs(paths ?? const <String>[], selectedTool);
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
          'fileName': _fileNameFromPath(path),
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
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = 'İndirme hatası: ${e.message ?? e.code}';
      });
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
        signaturePngPath = null;
        lastOcrText = null;
        outputPaths = [];
        processedItems = [];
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

  void _openProSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFB300).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.workspace_premium, size: 16, color: Color(0xFFE65100)),
                          SizedBox(width: 4),
                          Text('Tospik Pro', style: TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Tarama ve PDF iş akışını hızlandır',
                    style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                const _ProFeatureItem(text: 'Sınırsız yerel PDF birleştirme, bölme ve sıkıştırma'),
                const _ProFeatureItem(text: '4 köşeden perspektif düzeltme ve belge filtreleri'),
                const _ProFeatureItem(text: 'Çoklu dil OCR ve TXT/DOCX dışa aktarım'),
                const _ProFeatureItem(text: 'Özel imza ve filigran profilleri'),
                const SizedBox(height: 16),
                _PlanOptionCard(
                  title: 'Yıllık plan',
                  subtitle: 'Esnek uzun dönem kullanımı',
                  priceText: 'Önizleme',
                  badge: 'AVANTAJLI',
                  selected: selectedPlan == 'annual',
                  onTap: () => setSheetState(() => selectedPlan = 'annual'),
                ),
                const SizedBox(height: 8),
                _PlanOptionCard(
                  title: 'Aylık plan',
                  subtitle: 'İstediğin zaman yönet',
                  priceText: 'Önizleme',
                  selected: selectedPlan == 'monthly',
                  onTap: () => setSheetState(() => selectedPlan = 'monthly'),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFFB300),
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Tospik Pro plan seçimi kaydedildi.')),
                      );
                    },
                    child: const Text('Plan Seçimini Onayla', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
    final tempSelected = Set<String>.from(selectedOcrLangs);
    final tempDownloaded = Set<String>.from(downloadedOcrLangs);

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
                  title: Text(_tr('ocr_lang'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${tempSelected.length} dil seçili'),
                  trailing: TextButton(
                    onPressed: () async {
                      if (tempSelected.isEmpty) tempSelected.add('tr');
                      setState(() {
                        selectedOcrLangs = Set<String>.from(tempSelected);
                        downloadedOcrLangs = Set<String>.from(tempDownloaded);
                      });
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
                      final downloaded = tempDownloaded.contains(item.code);
                      final checked = tempSelected.contains(item.code);
                      return ListTile(
                        onTap: () {
                          setModalState(() {
                            if (!downloaded) {
                              tempDownloaded.add(item.code);
                              tempSelected.add(item.code);
                            } else if (checked) {
                              tempSelected.remove(item.code);
                            } else {
                              tempSelected.add(item.code);
                            }
                          });
                        },
                        title: Text(item.name),
                        trailing: downloaded
                            ? Checkbox(
                                value: checked,
                                activeColor: const Color(0xFFE53935),
                                onChanged: (v) {
                                  setModalState(() {
                                    if (v == true) {
                                      tempSelected.add(item.code);
                                    } else {
                                      tempSelected.remove(item.code);
                                    }
                                  });
                                },
                              )
                            : IconButton(
                                tooltip: 'Dil paketini indir',
                                icon: const Icon(Icons.download_outlined),
                                onPressed: () {
                                  setModalState(() {
                                    tempDownloaded.add(item.code);
                                    tempSelected.add(item.code);
                                  });
                                },
                              ),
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
                      value: progress,
                      strokeWidth: 10,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF34C759)),
                    ),
                  ),
                  Text('$pct%', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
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
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE53935), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                    onPressed: () => setState(() {
                      showCompleted = false;
                      currentTab = 1;
                    }),
                    child: const Text('Dosyalara git', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 12),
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

  Widget _buildHomeTab() {
    final recent = processedItems.take(6).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFFE53935),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tospik Tarayıcı & PDF', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('Canlı kamera ile belge tara, 4 köşeden hizala ve kaydet.', style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    FilledButton.tonalIcon(onPressed: openLiveCameraScanner, icon: const Icon(Icons.photo_camera), label: const Text('Canlı Tara')),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
                      onPressed: () => setState(() => currentTab = 2),
                      child: Text(_tr('tools')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Son İşlemler', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (recent.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text('Henüz işlem yok. Tarayıcı sekmesinden canlı çekim başlatabilirsin.', style: TextStyle(color: Colors.grey.shade600)),
            ),
          )
        else
          ...recent.map(
            (item) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => item.ext == 'PDF' ? _openScanDocumentDetail(item) : openItem(item),
                leading: Icon(item.isImageScan ? Icons.image : Icons.picture_as_pdf, color: Colors.red.shade700),
                title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${item.tool} • ${_formatDate(item.createdAt)}'),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          ),
      ],
    );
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
                          : _openScanDocumentDetail(item),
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
                          if (v == 'delete') setState(() => processedItems.remove(item));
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
    final activeOcrNames = _ocrLanguages.where((l) => selectedOcrLangs.contains(l.code)).map((l) => l.name).join(', ');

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
              ListTile(leading: const Icon(Icons.workspace_premium_outlined), title: Text(_tr('subscription')), subtitle: Text(_tr('free')), trailing: const Icon(Icons.chevron_right), onTap: _openProSheet),
              const Divider(height: 1),
              Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFF37474F), borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Sınırsız kullanım için Tospik Pro\'yu keşfet', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                          SizedBox(height: 4),
                          Text('Gelişmiş tarama, çoklu OCR ve araç seçenekleri', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFFB300), foregroundColor: Colors.black87), onPressed: _openProSheet, child: const Text('İncele')),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.restore_outlined), title: Text(_tr('restore_purchases')), onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Geri yüklenecek satın alım bulunamadı.')))),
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
              ListTile(leading: const Icon(Icons.document_scanner_outlined), title: Text(_tr('ocr_lang')), subtitle: Text(activeOcrNames.isEmpty ? 'Seçilmedi' : activeOcrNames), trailing: const Icon(Icons.chevron_right), onTap: _openOcrLanguageSheet),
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
    final visibleTools = tools.where((t) {
      final matchesCat = toolCategory == 'Tümü' || t.category == toolCategory;
      final q = searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty || t.label.toLowerCase().contains(q);
      return matchesCat && matchesQuery;
    }).toList();

    final hasOutput = outputPaths.isNotEmpty;
    final multiPick = _multiPick;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: 'Araç ara (ör. Sıkıştır, İmzala, OCR)...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onChanged: (v) => setState(() => searchQuery = v),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: categories.map((c) => ChoiceChip(label: Text(c), selected: toolCategory == c, onSelected: (_) => setState(() => toolCategory = c))).toList()),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: visibleTools.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.96),
          itemBuilder: (context, index) {
            final tool = visibleTools[index];
            final isSelected = tool.id == selectedTool;
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: isBusy ? null : () => setState(() {
                _extraValues.clear();
                selectedName = null;
                selectedSize = null;
                selectedTool = tool.id;
                selectedUris = [];
                cachedPath = null;
                outputPaths = [];
                lastOcrText = null;
                statusMessage = '${tool.label} seçildi.';
              }),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isSelected ? tool.color.withValues(alpha: 0.08) : Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isSelected ? tool.color : Colors.grey.shade300, width: isSelected ? 2 : 1),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(width: 46, height: 46, decoration: BoxDecoration(color: tool.color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(13)), child: Icon(tool.icon, color: tool.color, size: 25)),
                    const SizedBox(height: 8),
                    Text(tool.shortLabel, textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontSize: 12, height: 1.2, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600)),
                  ],
                ),
              ),
            );
          },
        ),
        if (selectedTool == 'PDF Sıkıştır') ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Profil:', style: TextStyle(fontWeight: FontWeight.w600)),
                  ChoiceChip(label: const Text('Düşük'), selected: compressLevel == 'low', onSelected: (_) => setState(() => compressLevel = 'low')),
                  ChoiceChip(label: const Text('Orta'), selected: compressLevel == 'medium', onSelected: (_) => setState(() => compressLevel = 'medium')),
                  ChoiceChip(label: const Text('Yüksek'), selected: compressLevel == 'high', onSelected: (_) => setState(() => compressLevel = 'high')),
                ],
              ),
            ),
          ),
        ],
        if (selectedTool == 'PDF İmzala') ...[
          const SizedBox(height: 14),
          Card(child: Padding(padding: const EdgeInsets.all(12), child: OutlinedButton.icon(onPressed: isBusy ? null : openSignaturePad, icon: const Icon(Icons.gesture), label: Text(signaturePngPath == null ? 'İmza Çiz' : 'İmzayı Yeniden Çiz (Hazır)')))),
        ],
        if (selectedTool == 'PDF Oluştur' || selectedTool == 'Metinden DOCX') ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(controller: _createTitleController, decoration: const InputDecoration(labelText: 'Belge başlığı', border: OutlineInputBorder()), onChanged: (v) => createPdfTitle = v),
                  const SizedBox(height: 10),
                  TextField(controller: _createBodyController, maxLines: selectedTool == 'Metinden DOCX' ? 8 : 4, decoration: const InputDecoration(labelText: 'Metin', border: OutlineInputBorder()), onChanged: (v) => createPdfBody = v),
                ],
              ),
            ),
          ),
        ],
        if (selectedTool == 'PDF Ayır') ...[
          const SizedBox(height: 14),
          Card(child: Padding(padding: const EdgeInsets.all(12), child: TextField(controller: _splitController, decoration: const InputDecoration(labelText: 'Sayfa aralığı (ör. 1-2)', border: OutlineInputBorder()), onChanged: (v) => splitRange = v))),
        ],
        if (selectedTool == 'Sayfa Numaraları') ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(label: const Text('Alt Orta'), selected: pageNumberPosition == 'bottom_center', onSelected: (_) => setState(() => pageNumberPosition = 'bottom_center')),
                  ChoiceChip(label: const Text('Alt Sağ'), selected: pageNumberPosition == 'bottom_right', onSelected: (_) => setState(() => pageNumberPosition = 'bottom_right')),
                  ChoiceChip(label: const Text('Üst Orta'), selected: pageNumberPosition == 'top_center', onSelected: (_) => setState(() => pageNumberPosition = 'top_center')),
                ],
              ),
            ),
          ),
        ],
        if (selectedTool == 'Filigran') ...[
          const SizedBox(height: 14),
          Card(child: Padding(padding: const EdgeInsets.all(12), child: TextField(controller: _watermarkController, decoration: const InputDecoration(labelText: 'Filigran metni', border: OutlineInputBorder()), onChanged: (v) => watermarkText = v))),
        ],
        if (selectedTool == 'PDF Döndür') ...[
          const SizedBox(height: 14),
          Card(child: Padding(padding: const EdgeInsets.all(12), child: Wrap(spacing: 8, children: [for (final deg in [90, 180, 270]) ChoiceChip(label: Text('$deg°'), selected: rotateDegrees == deg, onSelected: (_) => setState(() => rotateDegrees = deg))]))),
        ],
        if (selectedTool == 'Resim Sıkıştır') ...[
          const SizedBox(height: 14),
          Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('JPEG Kalitesi: %$imageQuality'), Slider(min: 30, max: 95, divisions: 13, value: imageQuality.toDouble(), onChanged: (v) => setState(() => imageQuality = v.round()))]))),
        ],
        if (_extraToolIds.contains(selectedTool)) _buildExtraToolOptions(),
        const SizedBox(height: 16),
        if (selectedTool != 'Metinden DOCX')
          OutlinedButton.icon(onPressed: isBusy ? null : pickFileNative, icon: const Icon(Icons.folder_open), label: Text(multiPick ? 'Dosyaları Seç' : 'Dosya Seç')),
        const SizedBox(height: 10),
        FilledButton.icon(onPressed: isBusy ? null : startFlow, icon: const Icon(Icons.auto_fix_high), label: Text('Başlat: $selectedTool')),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: OutlinedButton.icon(onPressed: (!isBusy && hasOutput) ? () => savePaths(outputPaths) : null, icon: const Icon(Icons.download), label: const Text('İndir'))),
            const SizedBox(width: 12),
            Expanded(child: OutlinedButton.icon(onPressed: (!isBusy && hasOutput) ? () => sharePaths(outputPaths) : null, icon: const Icon(Icons.share), label: const Text('Paylaş'))),
          ],
        ),
        const SizedBox(height: 14),
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(statusMessage, style: const TextStyle(fontSize: 14)))),
      ],
    );
  }

  Widget _buildFilesTab() {
    final filters = ['Tümü', 'DOCX', 'PDF', 'JPG', 'PNG', 'WEBP', 'TXT', 'PPTX', 'XLSX'];
    final filtered = filesFilter == 'Tümü' ? processedItems : processedItems.where((e) => e.ext == filesFilter).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Expanded(child: Wrap(spacing: 8, children: filters.map((f) => ChoiceChip(label: Text(f), selected: filesFilter == f, onSelected: (_) => setState(() => filesFilter = f))).toList())),
              IconButton(tooltip: gridViewFiles ? 'Liste görünümü' : 'Izgara görünümü', icon: Icon(gridViewFiles ? Icons.view_list : Icons.grid_view), onPressed: () => setState(() => gridViewFiles = !gridViewFiles)),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(child: Text('Henüz dönüştürülmüş dosya yok.', style: TextStyle(color: Colors.grey.shade600)))
              : gridViewFiles
                  ? GridView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.15),
                      itemBuilder: (context, i) {
                        final item = filtered[i];
                        return Card(
                          child: InkWell(
                            onTap: () => item.ext == 'PDF' ? _openScanDocumentDetail(item) : openItem(item),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.insert_drive_file, size: 36, color: Color(0xFFE53935)),
                                  const SizedBox(height: 8),
                                  Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return Card(
                          child: ListTile(
                            onTap: () => item.ext == 'PDF' ? _openScanDocumentDetail(item) : openItem(item),
                            leading: CircleAvatar(backgroundColor: const Color(0xFFE53935).withValues(alpha: 0.12), child: Text(item.ext, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFFE53935)))),
                            title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text('${item.tool} • ${_formatDate(item.createdAt)}'),
                            trailing: PopupMenuButton<String>(
                              onSelected: (v) {
                                if (v == 'open') openItem(item);
                                if (v == 'sheet') _openScanDocumentDetail(item);
                                if (v == 'save') savePaths([item.path]);
                                if (v == 'share') sharePaths([item.path]);
                                if (v == 'remove') setState(() => processedItems.remove(item));
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'open', child: Text('Aç')),
                                PopupMenuItem(value: 'sheet', child: Text('Belge Detayı / OCR')),
                                PopupMenuItem(value: 'save', child: Text('İndir')),
                                PopupMenuItem(value: 'share', child: Text('Paylaş')),
                                PopupMenuItem(value: 'remove', child: Text('Listeden kaldır')),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (showProcessing) {
      body = _buildProcessingView();
    } else if (showCompleted) {
      body = _buildCompletedView();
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

    final showFab = !showProcessing && !showCompleted && (currentTab == 3 || currentTab == 1);

    return Scaffold(
      appBar: AppBar(
        title: Text(showProcessing || showCompleted ? 'Tospik PDF' : appTitle),
        centerTitle: true,
        actions: [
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
      bottomNavigationBar: (showProcessing || showCompleted)
          ? null
          : NavigationBar(
              selectedIndex: currentTab,
              indicatorColor: const Color(0xFFFFCDD2),
              onDestinationSelected: (i) => setState(() {
                currentTab = i;
                fabMenuOpen = false;
              }),
              destinations: [
                NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: _tr('home')),
                NavigationDestination(icon: const Icon(Icons.folder_outlined), selectedIcon: const Icon(Icons.folder), label: _tr('files')),
                NavigationDestination(icon: const Icon(Icons.build_outlined), selectedIcon: const Icon(Icons.build), label: _tr('tools')),
                NavigationDestination(icon: const Icon(Icons.crop_free), selectedIcon: const Icon(Icons.document_scanner), label: _tr('scanner')),
                NavigationDestination(icon: const Icon(Icons.settings_outlined), selectedIcon: const Icon(Icons.settings), label: _tr('settings')),
              ],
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
    final cleanPdf = '$next.pdf';
    final renamed = await file.rename('${file.parent.path}/$cleanPdf');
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
  final GlobalKey _padKey = GlobalKey();

  Future<void> _exportPng() async {
    if (_strokes.isEmpty) {
      Navigator.pop(context);
      return;
    }
    const w = 600.0;
    const h = 260.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..color = const Color(0xFF102A43)..strokeWidth = 5.0..strokeCap = StrokeCap.round..style = PaintingStyle.stroke;

    final box = _padKey.currentContext?.findRenderObject() as RenderBox?;
    final sx = box != null && box.size.width > 0 ? w / box.size.width : 1.0;
    final sy = box != null && box.size.height > 0 ? h / box.size.height : 1.0;

    for (final stroke in _strokes) {
      if (stroke.length == 1) {
        canvas.drawCircle(Offset(stroke.first.dx * sx, stroke.first.dy * sy), 2.5, paint..style = PaintingStyle.fill);
        paint.style = PaintingStyle.stroke;
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx * sx, stroke.first.dy * sy);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx * sx, stroke[i].dy * sy);
      }
      canvas.drawPath(path, paint);
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(w.toInt(), h.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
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
          key: _padKey,
          decoration: BoxDecoration(color: const Color(0xFFFDFEFE), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade400)),
          child: GestureDetector(
            onPanStart: (d) => setState(() => _strokes.add([d.localPosition])),
            onPanUpdate: (d) => setState(() => _strokes.last.add(d.localPosition)),
            child: CustomPaint(painter: _SignaturePainter(_strokes), size: Size.infinite),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => setState(() => _strokes.clear()), child: const Text('Temizle')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
        FilledButton(onPressed: _exportPng, child: const Text('Kaydet')),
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

class _ProFeatureItem extends StatelessWidget {
  final String text;
  const _ProFeatureItem({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [const Icon(Icons.check_circle, size: 18, color: Color(0xFF2E7D32)), const SizedBox(width: 10), Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5)))]));
  }
}

class _PlanOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String priceText;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  const _PlanOptionCard({required this.title, required this.subtitle, required this.priceText, this.badge, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: selected ? const Color(0xFFFFB300) : Colors.grey.shade300, width: selected ? 2 : 1)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                      if (badge != null) ...[
                        const SizedBox(width: 8),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: const Color(0xFF2E7D32), borderRadius: BorderRadius.circular(6)), child: Text(badge!, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                ],
              ),
            ),
            Text(priceText, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(width: 10),
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off, color: selected ? const Color(0xFFFFB300) : Colors.grey),
          ],
        ),
      ),
    );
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
