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
    return 'DOSYA';
  }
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

List<Offset> _reorderCorners(List<Offset> pts) {
  if (pts.length != 4) return pts;
  // Merkez
  final cx = (pts[0].dx + pts[1].dx + pts[2].dx + pts[3].dx) / 4;
  final cy = (pts[0].dy + pts[1].dy + pts[2].dy + pts[3].dy) / 4;
  // Açıya göre sırala: sol-üst, sağ-üst, sağ-alt, sol-alt
  final sorted = List<Offset>.from(pts)
    ..sort((a, b) {
      final aa = math.atan2(a.dy - cy, a.dx - cx);
      final bb = math.atan2(b.dy - cy, b.dx - cx);
      return aa.compareTo(bb);
    });
  // atan2 sıralaması TL'den başlamaz, TL'yi başa al
  var start = 0;
  var best = double.infinity;
  for (var i = 0; i < 4; i++) {
    final d = sorted[i].dx * sorted[i].dx + sorted[i].dy * sorted[i].dy;
    if (d < best) {
      best = d;
      start = i;
    }
  }
  return [
    sorted[start],
    sorted[(start + 1) % 4],
    sorted[(start + 2) % 4],
    sorted[(start + 3) % 4],
  ];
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

List<double> _matrixForFilter(String filter) {
  switch (filter) {
    case 'original':
      return const <double>[
        1.0, 0.0, 0.0, 0.0, 0.0,
        0.0, 1.0, 0.0, 0.0, 0.0,
        0.0, 0.0, 1.0, 0.0, 0.0,
        0.0, 0.0, 0.0, 1.0, 0.0,
      ];
    case 'photo':
      return const <double>[
        1.06, 0.0, 0.0, 0.0, -8.0,
        0.0, 1.06, 0.0, 0.0, -8.0,
        0.0, 0.0, 1.06, 0.0, -8.0,
        0.0, 0.0, 0.0, 1.0, 0.0,
      ];
    case 'bw':
      return const <double>[
        0.44, 0.86, 0.16, 0.0, -78.0,
        0.44, 0.86, 0.16, 0.0, -78.0,
        0.44, 0.86, 0.16, 0.0, -78.0,
        0.0, 0.0, 0.0, 1.0, 0.0,
      ];
    case 'mono':
      return const <double>[
        0.52, 1.02, 0.20, 0.0, -112.0,
        0.52, 1.02, 0.20, 0.0, -112.0,
        0.52, 1.02, 0.20, 0.0, -112.0,
        0.0, 0.0, 0.0, 1.0, 0.0,
      ];
    default:
      return const <double>[
        1.14, 0.0, 0.0, 0.0, -18.0,
        0.0, 1.14, 0.0, 0.0, -18.0,
        0.0, 0.0, 1.14, 0.0, -18.0,
        0.0, 0.0, 0.0, 1.0, 0.0,
      ];
  }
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
  ];

  Future<List<Offset>> _detectCornersForPath(String path) async {
    try {
      final res = await _channel.invokeListMethod<dynamic>(
        'detectDocumentCorners',
        {'path': path},
      );
      if (res != null && res.length == 4) {
        final pts = <Offset>[];
        for (final item in res) {
          if (item is List && item.length >= 2) {
            final x = (item[0] as num).toDouble().clamp(0.0, 1.0);
            final y = (item[1] as num).toDouble().clamp(0.0, 1.0);
            pts.add(Offset(x, y));
          }
        }
        if (pts.length == 4) return _reorderCorners(pts);
      }
    } catch (_) {}
    return const [
      Offset(0.08, 0.08),
      Offset(0.92, 0.08),
      Offset(0.92, 0.92),
      Offset(0.08, 0.92),
    ];
  }

  Future<String?> _renderCroppedPreview(ScanPageDraft draft) async {
    try {
      final outPath = await _channel.invokeMethod<String>(
        'cropPreviewPage',
        {
          'path': draft.sourcePath,
          'filter': draft.filter,
          'rotateDeg': ((draft.rotateDeg % 360) + 360) % 360,
          'contrast': draft.contrast,
          'brightness': draft.brightness,
          'corners': draft.corners
              .map((c) => [c.dx.clamp(0.0, 1.0), c.dy.clamp(0.0, 1.0)])
              .toList(),
        },
      );
      if (outPath != null && outPath.isNotEmpty && File(outPath).existsSync()) {
        draft.processedPreviewPath = outPath;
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

  Future<void> openLiveCameraScanner() async {
    if (isBusy) return;
    setState(() => fabMenuOpen = false);
    final allowed = await _ensureCameraPermission();
    if (!allowed || !mounted) return;

    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;

    final capturedPath = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => _LiveCameraScannerPage(
          channel: _channel,
          detectCorners: _detectCornersForPath,
        ),
      ),
    );
    if (capturedPath == null || capturedPath.isEmpty || !mounted) return;
    await _runScanPipelineForPath(capturedPath);
  }

  Future<void> _runScanPipelineForPath(String path) async {
    final detected = await _detectCornersForPath(path);
    if (!mounted) return;

    final draft = ScanPageDraft(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      sourcePath: path,
      filter: 'document',
      contrast: 1.08,
      brightness: -0.02,
      corners: detected,
    );

    final confirmedCorners = await Navigator.push<List<Offset>>(
      context,
      MaterialPageRoute(
        builder: (_) => _CornerCropStepPage(
          page: draft,
          onAutoDetect: () => _detectCornersForPath(draft.sourcePath),
        ),
      ),
    );
    if (!mounted) return;
    if (confirmedCorners == null || confirmedCorners.length != 4) {
      await openLiveCameraScanner();
      return;
    }
    draft.corners = confirmedCorners;

    await _renderCroppedPreview(draft);
    if (!mounted) return;

    final editedDraft = await Navigator.push<ScanPageDraft>(
      context,
      MaterialPageRoute(
        builder: (_) => _ScanPageEditorScreen(
          page: draft,
          onDetectCorners: () => _detectCornersForPath(draft.sourcePath),
          onRenderCroppedPreview: _renderCroppedPreview,
        ),
      ),
    );
    if (!mounted || editedDraft == null) return;

    setState(() {
      scanPages = [...scanPages, editedDraft];
      activeScanIndex = scanPages.length - 1;
      scannerSubTab = 0;
      currentTab = 3;
    });

    await _saveScanDraftWithDialog(editedDraft);
  }

  Future<void> _saveScanDraftWithDialog(ScanPageDraft draft) async {
    final defaultName = 'Belge ${processedItems.length + 1}';
    final saveCfg = await showDialog<_ScanSaveConfig>(
      context: context,
      builder: (_) => _ScanSaveDialog(defaultName: defaultName),
    );
    if (saveCfg == null || !mounted) return;

    setState(() => isBusy = true);
    _startProgressSimulation(
      saveCfg.saveAsPdf ? 'PDF Olarak Kaydet' : 'Görsel Olarak Kaydet',
    );

    try {
      final payload = [
        {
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
        },
      );
      final normalized = _normalizeExportResult(rawOut);
      final pdfPath = normalized['pdfPath'] as String;
      final previews = normalized['previewPaths'] as List<String>;
      final bestPreview = previews.isNotEmpty
          ? previews.first
          : (draft.processedPreviewPath ?? draft.sourcePath);

      if (!mounted) return;
      if (saveCfg.saveAsPdf) {
        final list = pdfPath.isEmpty ? <String>[] : [pdfPath];
        _registerOutputs(
          list,
          'Belge Tara',
          pagePreviewPaths: previews.isEmpty ? [bestPreview] : previews,
          isImageScan: false,
          customName: '${saveCfg.docName}.pdf',
        );
        setState(() {
          scannerSubTab = 1;
          filesFilter = 'PDF';
        });
      } else {
        _registerOutputs(
          [bestPreview],
          'Taranan Görsel',
          pagePreviewPaths: [bestPreview],
          isImageScan: true,
          customName: saveCfg.docName,
        );
        setState(() {
          scannerSubTab = 0;
          filesFilter = 'JPG';
        });
      }
      _finishProgress(success: true);
    } on PlatformException catch (e) {
      if (!mounted) return;
      _finishProgress(success: false);
      setState(() => statusMessage = 'Kaydetme hatası: ${e.message ?? e.code}');
    }
  }

  Future<void> pickGalleryForScanner() async {
    if (isBusy) return;
    setState(() {
      isBusy = true;
      fabMenuOpen = false;
    });
    try {
      final uris = await _channel.invokeListMethod<String>(
        'pickFiles',
        {'mimeType': 'image/*', 'allowMultiple': false},
      );
      if (!mounted) return;
      final list = (uris ?? const <String>[]).where((u) => u.isNotEmpty).toList();
      if (list.isEmpty) {
        setState(() => isBusy = false);
        return;
      }
      final meta = await _channel.invokeMapMethod<String, dynamic>(
        'getFileMeta',
        {'uri': list.first},
      );
      final p = meta?['cachedPath'] as String?;
      setState(() => isBusy = false);
      if (p != null && p.isNotEmpty && mounted) {
        await _runScanPipelineForPath(p);
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = 'Galeri hatası: ${e.message ?? e.code}';
      });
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
      final allowMultiple = selectedTool == 'PDF Birleştir' ||
          selectedTool == 'Resim Sıkıştır' ||
          selectedTool == 'PDF Oluştur';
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

  Future<void> startFlow() async {
    if (isBusy) return;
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
                            ? Image.file(File(thumb), fit: BoxFit.cover)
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
              Text('Sürüm 1.0.0 • Revizyon 2026-12-25', style: TextStyle(color: Colors.grey, fontSize: 12)),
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
    final multiPick = selectedTool == 'PDF Birleştir' || selectedTool == 'Resim Sıkıştır' || selectedTool == 'PDF Oluştur';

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
              onTap: () => setState(() {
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
        if (selectedTool == 'PDF Oluştur') ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(controller: _createTitleController, decoration: const InputDecoration(labelText: 'Belge başlığı', border: OutlineInputBorder()), onChanged: (v) => createPdfTitle = v),
                  const SizedBox(height: 10),
                  TextField(controller: _createBodyController, maxLines: 4, decoration: const InputDecoration(labelText: 'Metin', border: OutlineInputBorder()), onChanged: (v) => createPdfBody = v),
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
        const SizedBox(height: 16),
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
    final filters = ['Tümü', 'DOCX', 'PDF', 'JPG', 'TXT'];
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

  const _CornerCropStepPage({required this.page, required this.onAutoDetect});

  @override
  State<_CornerCropStepPage> createState() => _CornerCropStepPageState();
}

class _CornerCropStepPageState extends State<_CornerCropStepPage> {
  late List<Offset> _corners;
  int? _draggingCornerIndex;
  int? _draggingEdgeIndex; // 0: üst, 1: sağ, 2: alt, 3: sol
  Offset? _lastPanLocal;
  Size _imageSize = const Size(3, 4);

  @override
  void initState() {
    super.initState();
    _corners = List<Offset>.from(widget.page.corners);
    _resolveImageSize();
  }

  void _resolveImageSize() {
    final file = File(widget.page.sourcePath);
    if (!file.existsSync()) return;
    final img = FileImage(file);
    final stream = img.resolve(const ImageConfiguration());
    stream.addListener(
      ImageStreamListener((info, _) {
        if (!mounted) return;
        setState(() {
          _ima