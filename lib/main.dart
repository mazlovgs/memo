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
  original('Orijinal', 'original'),
  vibrant('Vibrant', 'document'),
  softTone('Soft Tone', 'document'),
  gray('Gri', 'gray'),
  bw('B&W', 'bw'),
  carbonBlack('Carbon Black', 'mono');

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
  final String? signaturePath;
  final String? watermarkText;
  final List<TextOverlayItem> textOverlays;

  const ScannedPageEdit({
    required this.sourcePath,
    this.filter = ScanColorFilter.original,
    this.contrast = 1.0,
    this.brightness = 0.0,
    this.rotateDeg = 0,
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

  ProcessedItem({
    required this.path,
    required this.name,
    required this.tool,
    required this.mimeType,
    required this.createdAt,
  });

  String get ext {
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
  String filter; // original, document, bw, mono, gray
  int rotateDeg;
  double contrast;
  double brightness;
  String? watermarkText;
  String? signaturePath;
  List<TextOverlayItem> textOverlays;
  List<Offset> corners;

  ScanPageDraft({
    required this.id,
    required this.sourcePath,
    this.filter = 'document',
    this.rotateDeg = 0,
    this.contrast = 1.25,
    this.brightness = 0.0,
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
      case 'gray':
        return ScanColorFilter.gray;
      case 'bw':
        return ScanColorFilter.bw;
      case 'mono':
        return ScanColorFilter.carbonBlack;
      case 'document':
        return ScanColorFilter.vibrant;
      default:
        return ScanColorFilter.original;
    }
  }

  ScannedPageEdit toEditModel() {
    return ScannedPageEdit(
      sourcePath: sourcePath,
      filter: colorFilterEnum,
      contrast: contrast,
      brightness: brightness,
      rotateDeg: rotateDeg,
      signaturePath: signaturePath,
      watermarkText: watermarkText,
      textOverlays: List<TextOverlayItem>.from(textOverlays),
    );
  }

  void applyEditModel(ScannedPageEdit edit) {
    filter = edit.filter.nativeKey;
    contrast = edit.contrast;
    brightness = edit.brightness;
    rotateDeg = edit.rotateDeg;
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
    ToolSpec(
      id: 'PDF Birleştir',
      label: 'PDF Birleştir',
      shortLabel: 'PDF\nBirleştir',
      icon: Icons.merge_rounded,
      color: Color(0xFFE53935),
      category: 'PDF',
    ),
    ToolSpec(
      id: 'PDF Ayır',
      label: 'PDF Ayır',
      shortLabel: 'PDF\nAyır',
      icon: Icons.call_split_rounded,
      color: Color(0xFFD81B60),
      category: 'PDF',
    ),
    ToolSpec(
      id: 'PDF Sıkıştır',
      label: 'PDF Sıkıştır',
      shortLabel: 'PDF\nSıkıştır',
      icon: Icons.compress_rounded,
      color: Color(0xFF7CB342),
      category: 'PDF',
    ),
    ToolSpec(
      id: 'PDF -> Word',
      label: 'PDF -> Word',
      shortLabel: 'PDF\'den\nWord\'e',
      icon: Icons.description_rounded,
      color: Color(0xFF1E88E5),
      category: 'Dönüştür',
    ),
    ToolSpec(
      id: 'Word -> PDF',
      label: 'Word -> PDF',
      shortLabel: 'Word\'den\nPDF\'ye',
      icon: Icons.picture_as_pdf_rounded,
      color: Color(0xFF1565C0),
      category: 'Dönüştür',
    ),
    ToolSpec(
      id: 'PDF -> JPG',
      label: 'PDF -> JPG',
      shortLabel: 'PDF\'den\nJPG\'ye',
      icon: Icons.photo_library_rounded,
      color: Color(0xFFF9A825),
      category: 'Görsel',
    ),
    ToolSpec(
      id: 'JPG -> PDF',
      label: 'JPG -> PDF',
      shortLabel: 'JPG\'den\nPDF\'ye',
      icon: Icons.image_rounded,
      color: Color(0xFFFB8C00),
      category: 'Görsel',
    ),
    ToolSpec(
      id: 'PDF Döndür',
      label: 'PDF Döndür',
      shortLabel: 'PDF\'yi\nDöndür',
      icon: Icons.rotate_right_rounded,
      color: Color(0xFF8E24AA),
      category: 'PDF',
    ),
    ToolSpec(
      id: 'Sayfa Numaraları',
      label: 'Sayfa Numaraları',
      shortLabel: 'Sayfa\nNumaraları',
      icon: Icons.format_list_numbered_rounded,
      color: Color(0xFF5E35B1),
      category: 'PDF',
    ),
    ToolSpec(
      id: 'Filigran',
      label: 'Filigran',
      shortLabel: 'Filigran\nEkle',
      icon: Icons.branding_watermark_rounded,
      color: Color(0xFFC2185B),
      category: 'PDF',
    ),
    ToolSpec(
      id: 'PDF İmzala',
      label: 'PDF İmzala',
      shortLabel: 'PDF\nİmzala',
      icon: Icons.draw_rounded,
      color: Color(0xFF283593),
      category: 'PDF',
    ),
    ToolSpec(
      id: 'OCR PDF',
      label: 'OCR PDF',
      shortLabel: 'OCR\nPDF',
      icon: Icons.document_scanner_rounded,
      color: Color(0xFF2E7D32),
      category: 'Dönüştür',
    ),
    ToolSpec(
      id: 'PDF Oluştur',
      label: 'PDF Oluştur',
      shortLabel: 'PDF\nOluştur',
      icon: Icons.note_add_rounded,
      color: Color(0xFFEF6C00),
      category: 'PDF',
    ),
    ToolSpec(
      id: 'TXT Dışa Aktar',
      label: 'TXT Dışa Aktar',
      shortLabel: 'TXT\nAktar',
      icon: Icons.text_snippet_rounded,
      color: Color(0xFF00897B),
      category: 'Dönüştür',
    ),
    ToolSpec(
      id: 'Resim Sıkıştır',
      label: 'Resim Sıkıştır',
      shortLabel: 'Resim\nSıkıştır',
      icon: Icons.photo_size_select_small_rounded,
      color: Color(0xFF43A047),
      category: 'Görsel',
    ),
  ];

  String _tr(String key) {
    final lang = selectedAppLang;
    const dict = <String, Map<String, String>>{
      'home': {'tr': 'Ana Sayfa', 'de': 'Startseite', 'en': 'Home'},
      'files': {'tr': 'Dosyalar', 'de': 'Dateien', 'en': 'Files'},
      'tools': {'tr': 'Araçlar', 'de': 'Werkzeuge', 'en': 'Tools'},
      'scanner': {'tr': 'Tarayıcı', 'de': 'Scanner', 'en': 'Scanner'},
      'settings': {'tr': 'Ayarlar', 'de': 'Einstellungen', 'en': 'Settings'},
      'sign_in_or_up': {
        'tr': 'Oturum aç veya kaydol',
        'de': 'Anmelden oder registrieren',
        'en': 'Sign in or sign up',
      },
      'account': {'tr': 'Hesap', 'de': 'Konto', 'en': 'Account'},
      'subscription': {
        'tr': 'Mevcut abonelik',
        'de': 'Aktuelles Abo',
        'en': 'Current plan',
      },
      'free': {'tr': 'Ücretsiz', 'de': 'Kostenlos', 'en': 'Free'},
      'restore_purchases': {
        'tr': 'Satın alımları geri yükle',
        'de': 'Käufe wiederherstellen',
        'en': 'Restore purchases',
      },
      'preferences': {
        'tr': 'Tercihler',
        'de': 'Einstellungen',
        'en': 'Preferences',
      },
      'mobile_data': {
        'tr': 'Mobil veri kullanmadan önce sor',
        'de': 'Vor Mobilfunknutzung fragen',
        'en': 'Ask before using mobile data',
      },
      'dark_mode': {'tr': 'Gece modu', 'de': 'Dunkelmodus', 'en': 'Dark mode'},
      'app_lang': {
        'tr': 'Uygulama dili',
        'de': 'App-Sprache',
        'en': 'App language',
      },
      'ocr_lang': {'tr': 'OCR dili', 'de': 'OCR-Sprache', 'en': 'OCR language'},
      'clear_cache': {
        'tr': 'Önbelleği Temizle',
        'de': 'Cache leeren',
        'en': 'Clear cache',
      },
      'clear_cache_sub': {
        'tr': 'Geçici tarama, imza ve çıktı dosyalarını sil',
        'de': 'Temporäre Scan-, Signatur- und Ausgabedateien löschen',
        'en': 'Delete temporary scan, signature, and output files',
      },
      'more': {'tr': 'Daha Fazlası', 'de': 'Mehr', 'en': 'More'},
      'terms': {
        'tr': 'Şartlar ve Koşullar',
        'de': 'AGB',
        'en': 'Terms & Conditions',
      },
      'privacy': {
        'tr': 'Gizlilik Politikası',
        'de': 'Datenschutz',
        'en': 'Privacy Policy',
      },
      'about': {'tr': 'Hakkımızda', 'de': 'Über uns', 'en': 'About'},
      'support': {
        'tr': 'Yardım / İletişim',
        'de': 'Hilfe / Kontakt',
        'en': 'Help / Contact',
      },
      'share_app': {
        'tr': 'Uygulamayı Paylaş',
        'de': 'App teilen',
        'en': 'Share App',
      },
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
            processingStage = 'PDF paketleniyor...';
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

  void _registerOutputs(List<String> paths, String tool) {
    final now = DateTime.now();
    final added = paths
        .map(
          (p) => ProcessedItem(
            path: p,
            name: _fileNameFromPath(p),
            tool: tool,
            mimeType: _mimeForPath(p),
            createdAt: now,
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
      // Native tarafta requestCameraPermission tanımlı değilse önizleme kendi hatasını gösterir.
      return true;
    }
  }

  Future<void> openLiveCameraScanner() async {
    if (isBusy) return;
    setState(() => fabMenuOpen = false);
    final allowed = await _ensureCameraPermission();
    if (!allowed || !mounted) return;
    final capturedPath = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => _LiveCameraScannerPage(channel: _channel),
      ),
    );
    if (capturedPath == null || capturedPath.isEmpty || !mounted) return;
    _addScanDraft(capturedPath);
  }

  void _addScanDraft(String path) {
    final draft = ScanPageDraft(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      sourcePath: path,
      filter: 'document',
      contrast: 1.25,
    );
    setState(() {
      scanPages = [...scanPages, draft];
      activeScanIndex = scanPages.length - 1;
      scannerSubTab = 0;
      currentTab = 3;
      statusMessage = '${scanPages.length} taranmış sayfa hazır.';
    });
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
        {'mimeType': 'image/*', 'allowMultiple': true},
      );
      if (!mounted) return;
      final list = (uris ?? const <String>[]).where((u) => u.isNotEmpty).toList();
      if (list.isEmpty) {
        setState(() => isBusy = false);
        return;
      }
      final copied = <String>[];
      for (final uri in list) {
        final meta = await _channel.invokeMapMethod<String, dynamic>(
          'getFileMeta',
          {'uri': uri},
        );
        final p = meta?['cachedPath'] as String?;
        if (p != null && p.isNotEmpty) copied.add(p);
      }
      if (!mounted) return;
      final drafts = copied
          .map(
            (p) => ScanPageDraft(
              id: '${DateTime.now().microsecondsSinceEpoch}_${p.hashCode}',
              sourcePath: p,
              filter: 'document',
              contrast: 1.25,
            ),
          )
          .toList();
      setState(() {
        scanPages = [...scanPages, ...drafts];
        activeScanIndex = scanPages.isEmpty ? 0 : scanPages.length - 1;
        scannerSubTab = 0;
        currentTab = 3;
        isBusy = false;
        statusMessage = '${drafts.length} görsel tarayıcıya eklendi.';
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = 'Galeri hatası: ${e.message ?? e.code}';
      });
    }
  }

  Future<void> _openDocFilterSheet(ScanPageDraft page) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _DocFilterSheet(
        initial: page.toEditModel(),
        onApply: (updated) {
          setState(() => page.applyEditModel(updated));
        },
      ),
    );
  }

  Future<void> _editPageWatermark(ScanPageDraft page) async {
    final ctrl = TextEditingController(text: page.watermarkText ?? '');
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Filigran Ekle'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Filigran metni',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, ''),
            child: const Text('Temizle'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Uygula'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (res == null || !mounted) return;
    setState(() => page.watermarkText = res.isEmpty ? null : res);
  }

  Future<void> _addTextOverlayToPage(ScanPageDraft page) async {
    final ctrl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Metin Katmanı Ekle'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Sayfa üstü metin',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (text == null || text.isEmpty || !mounted) return;
    final offsetY = (0.18 + page.textOverlays.length * 0.08).clamp(0.15, 0.82);
    setState(() {
      page.textOverlays = [
        ...page.textOverlays,
        TextOverlayItem(
          text: text,
          normalizedPos: Offset(0.12, offsetY),
        ),
      ];
    });
  }

  Future<void> _attachSignatureToPage(ScanPageDraft page) async {
    final pngBytes = await showDialog<Uint8List>(
      context: context,
      builder: (_) => const _SignaturePadDialog(),
    );
    if (pngBytes == null || pngBytes.isEmpty || !mounted) return;
    try {
      final path = await _channel.invokeMethod<String>(
        'saveSignaturePng',
        {'bytes': pngBytes},
      );
      if (!mounted) return;
      setState(() {
        signaturePngPath = path;
        page.signaturePath = path;
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() => statusMessage = 'İmza hatası: ${e.message ?? e.code}');
    }
  }

  Future<void> _openScanResultSheet(ProcessedItem item) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _ScanResultSheet(
        initialPdfPath: item.path,
        initialName: item.name,
        channel: _channel,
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
              );
            }
          });
        },
      ),
    );
  }

  Future<void> exportScannedPagesToPdf() async {
    if (isBusy || scanPages.isEmpty) return;

    final saveCfg = await showDialog<_ScanSaveConfig>(
      context: context,
      builder: (_) => _ScanSaveDialog(
        defaultName: 'Tospik_Tarama_${DateTime.now().millisecondsSinceEpoch}',
      ),
    );
    if (saveCfg == null || !mounted) return;

    setState(() => isBusy = true);
    _startProgressSimulation('Belge Tara');

    try {
      final payload = scanPages
          .map(
            (p) => {
              'path': p.sourcePath,
              'filter': p.filter,
              'rotateDeg': p.rotateDeg,
              'contrast': p.contrast,
              'brightness': p.brightness,
              'watermarkText': p.watermarkText,
              'signaturePath': p.signaturePath,
              'textOverlays': p.textOverlays
                  .map(
                    (t) => {
                      'text': t.text,
                      'x': t.normalizedPos.dx,
                      'y': t.normalizedPos.dy,
                      'fontSize': t.fontSize,
                    },
                  )
                  .toList(),
              'corners': p.corners
                  .map((c) => [c.dx.clamp(0.0, 1.0), c.dy.clamp(0.0, 1.0)])
                  .toList(),
            },
          )
          .toList();

      var outPath = await _channel.invokeMethod<String>(
        'exportScannedPdf',
        {
          'pages': payload,
          'docName': saveCfg.docName,
        },
      );

      if (outPath != null && outPath.isNotEmpty) {
        final wm = scanPages
            .map((p) => p.watermarkText?.trim())
            .firstWhere((w) => w != null && w.isNotEmpty, orElse: () => null);
        if (wm != null) {
          try {
            final wmPath = await _channel.invokeMethod<String>(
              'addWatermark',
              {'cachedPath': outPath, 'text': wm},
            );
            if (wmPath != null && wmPath.isNotEmpty) outPath = wmPath;
          } catch (_) {}
        }

        final sig = scanPages
            .map((p) => p.signaturePath)
            .firstWhere((s) => s != null && s.isNotEmpty, orElse: () => null);
        if (sig != null) {
          try {
            final sigPath = await _channel.invokeMethod<String>(
              'signPdf',
              {'cachedPath': outPath, 'signaturePath': sig},
            );
            if (sigPath != null && sigPath.isNotEmpty) outPath = sigPath;
          } catch (_) {}
        }
      }

      if (!mounted) return;
      final list = outPath == null || outPath.isEmpty ? <String>[] : [outPath];
      _registerOutputs(list, 'Belge Tara');
      setState(() {
        scannerSubTab = 1;
        statusMessage = 'PDF kaydedildi: $outPath';
      });
      _finishProgress(success: list.isNotEmpty);
      if (list.isNotEmpty && mounted) {
        await _openScanResultSheet(processedItems.first);
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      _finishProgress(success: false);
      setState(() => statusMessage = 'Tarama PDF hatası: ${e.message ?? e.code}');
    }
  }

  Future<void> confirmDeleteScanPage(int index) async {
    if (index < 0 || index >= scanPages.length) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_outline, size: 40, color: Colors.red),
        title: const Text('Resmi sil'),
        content: const Text('Bu resmi silmek istediğinizden emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İPTAL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('DEVAM'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      setState(() {
        scanPages.removeAt(index);
        if (activeScanIndex >= scanPages.length) {
          activeScanIndex = math.max(0, scanPages.length - 1);
        }
      });
    }
  }

  Future<void> openSignaturePad() async {
    final pngBytes = await showDialog<Uint8List>(
      context: context,
      builder: (_) => const _SignaturePadDialog(),
    );
    if (pngBytes == null || pngBytes.isEmpty || !mounted) return;
    setState(() => isBusy = true);
    try {
      final path = await _channel.invokeMethod<String>(
        'saveSignaturePng',
        {'bytes': pngBytes},
      );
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
        {
          'sourcePath': item.path,
          'mimeType': item.mimeType,
        },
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
          'mimeType': selectedTool == 'PDF Oluştur'
              ? 'image/*'
              : _mimeForTool(selectedTool),
          'allowMultiple': allowMultiple,
        },
      );
      if (!mounted) return;
      final list =
          (uris ?? const <String>[]).where((u) => u.isNotEmpty).toList();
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
        final outPath = await _channel.invokeMethod<String>(
          'imagesToPdf',
          {'uris': selectedUris},
        );
        final list = outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'PDF oluşturuldu:\n$outPath';
      } else if (selectedTool == 'PDF Oluştur') {
        final outPath = await _channel.invokeMethod<String>(
          'createPdfFromContent',
          {
            'title': createPdfTitle.trim().isEmpty
                ? 'Tospik Belge'
                : createPdfTitle.trim(),
            'body': createPdfBody,
            'uris': selectedUris,
          },
        );
        final list = outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'Yeni PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF -> JPG') {
        final paths = await _channel.invokeListMethod<String>(
          'pdfToJpg',
          {'cachedPath': cachedPath},
        );
        final list = paths ?? const <String>[];
        _registerOutputs(list, selectedTool);
        statusMessage = '${list.length} sayfa JPG üretildi.';
      } else if (selectedTool == 'PDF Birleştir') {
        final outPath = await _channel.invokeMethod<String>(
          'mergePdfs',
          {'uris': selectedUris},
        );
        final list = outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'Birleşik PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF Ayır') {
        final outPath = await _channel.invokeMethod<String>(
          'splitPdf',
          {
            'cachedPath': cachedPath,
            'range': splitRange.trim().isEmpty ? '1' : splitRange.trim(),
          },
        );
        final list = outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'Ayrılmış PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF Sıkıştır') {
        final res = await _channel.invokeMapMethod<String, dynamic>(
          'compressPdf',
          {'cachedPath': cachedPath, 'level': compressLevel},
        );
        final outPath = res?['path'] as String?;
        final origBytes = (res?['origBytes'] as num?)?.toInt();
        final newBytes = (res?['newBytes'] as num?)?.toInt();
        final list = outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage =
            'Sıkıştırıldı: ${_formatSize(origBytes)} -> ${_formatSize(newBytes)}';
      } else if (selectedTool == 'Sayfa Numaraları') {
        final outPath = await _channel.invokeMethod<String>(
          'addPageNumbers',
          {'cachedPath': cachedPath, 'position': pageNumberPosition},
        );
        final list = outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'Numaralandırılmış PDF hazır:\n$outPath';
      } else if (selectedTool == 'Filigran') {
        final outPath = await _channel.invokeMethod<String>(
          'addWatermark',
          {
            'cachedPath': cachedPath,
            'text': watermarkText.trim().isEmpty ? 'TOSPİK' : watermarkText.trim(),
          },
        );
        final list = outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'Filigranlı PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF İmzala') {
        final outPath = await _channel.invokeMethod<String>(
          'signPdf',
          {'cachedPath': cachedPath, 'signaturePath': signaturePngPath},
        );
        final list = outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'İmzalı PDF hazır:\n$outPath';
      } else if (selectedTool == 'OCR PDF') {
        final res = await _channel.invokeMapMethod<String, dynamic>(
          'ocrPdfExtract',
          {
            'cachedPath': cachedPath,
            'sourceName': selectedName ?? 'belge.pdf',
            'languages': selectedOcrLangs.toList(),
          },
        );
        final txtPath = res?['txtPath'] as String?;
        final text = res?['text'] as String? ?? '';
        final list = txtPath == null || txtPath.isEmpty ? <String>[] : [txtPath];
        lastOcrText = text;
        _registerOutputs(list, selectedTool);
        statusMessage = 'OCR tamamlandı (${text.length} karakter).';
      } else if (selectedTool == 'PDF -> Word') {
        final outPath = await _channel.invokeMethod<String>(
          'pdfToDocx',
          {'cachedPath': cachedPath, 'sourceName': selectedName ?? 'belge.pdf'},
        );
        final list = outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'DOCX hazır:\n$outPath';
      } else if (selectedTool == 'Word -> PDF') {
        final outPath = await _channel.invokeMethod<String>(
          'docxToPdf',
          {'cachedPath': cachedPath, 'sourceName': selectedName ?? 'belge.docx'},
        );
        final list = outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF Döndür') {
        final outPath = await _channel.invokeMethod<String>(
          'rotatePdf',
          {'cachedPath': cachedPath, 'degrees': rotateDegrees},
        );
        final list = outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = '$rotateDegrees° döndürülmüş PDF hazır:\n$outPath';
      } else if (selectedTool == 'TXT Dışa Aktar') {
        final outPath = await _channel.invokeMethod<String>(
          'exportPdfToTxt',
          {'cachedPath': cachedPath, 'sourceName': selectedName ?? 'belge.pdf'},
        );
        final list = outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'TXT hazır:\n$outPath';
      } else if (selectedTool == 'Resim Sıkıştır') {
        final paths = await _channel.invokeListMethod<String>(
          'compressImages',
          {'uris': selectedUris, 'quality': imageQuality},
        );
        final list = paths ?? const <String>[];
        _registerOutputs(list, selectedTool);
        statusMessage = '${list.length} görsel sıkıştırıldı (%$imageQuality).';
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
        final saved = await _channel.invokeMethod<bool>(
          'saveFile',
          {
            'sourcePath': path,
            'fileName': _fileNameFromPath(path),
            'mimeType': _mimeForPath(path),
          },
        );
        if (saved == true) savedCount += 1;
      }
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = savedCount == 0
            ? 'İndirme iptal edildi.'
            : '$savedCount dosya indirildi.';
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
        await _channel.invokeMethod<void>(
          'shareFile',
          {'sourcePath': path, 'mimeType': _mimeForPath(path)},
        );
      } else {
        await _channel.invokeMethod<void>(
          'shareFiles',
          {'sourcePaths': paths, 'mimeType': _mimeForPaths(paths)},
        );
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
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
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
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tarama ve PDF iş akışını hızlandır',
                      style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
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
                            const SnackBar(
                              content: Text('Tospik Pro plan seçimi kaydedildi.'),
                            ),
                          );
                        },
                        child: const Text(
                          'Plan Seçimini Onayla',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openAppLanguageSheet() {
    var tempLang = selectedAppLang;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * 0.74,
                child: Column(
                  children: [
                    ListTile(
                      title: Text(_tr('app_lang'),
                          style: const TextStyle(fontWeight: FontWeight.bold)),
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
                            secondary: checked
                                ? const Icon(Icons.check, color: Color(0xFFE53935))
                                : null,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openOcrLanguageSheet() {
    final tempSelected = Set<String>.from(selectedOcrLangs);
    final tempDownloaded = Set<String>.from(downloadedOcrLangs);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * 0.74,
                child: Column(
                  children: [
                    ListTile(
                      title: Text(_tr('ocr_lang'),
                          style: const TextStyle(fontWeight: FontWeight.bold)),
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
            );
          },
        );
      },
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
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                  child: SelectableText(
                    content,
                    style: const TextStyle(height: 1.5, fontSize: 13.5),
                  ),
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
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(Color(0xFF34C759)),
                    ),
                  ),
                  Text(
                    '$pct%',
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const Text('İşleniyor...',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(processingStage,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                textAlign: TextAlign.center),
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
                painter: _ConfettiPainter(
                  progress: _confettiController.value,
                  particles: _particles,
                ),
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
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF34C759), width: 7),
                  ),
                  child: const Icon(Icons.check_rounded,
                      size: 64, color: Color(0xFF34C759)),
                ),
                const SizedBox(height: 24),
                const Text('İşlem tamamlandı',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(count > 1 ? '$count dosya hazır' : firstName,
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                    textAlign: TextAlign.center),
                if (lastOcrText != null && lastOcrText!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 160),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(lastOcrText!,
                          style: const TextStyle(fontSize: 12.5)),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE53935),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => setState(() {
                      showCompleted = false;
                      currentTab = 1;
                    }),
                    child: const Text('Dosyaya git',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isBusy ? null : () => savePaths(outputPaths),
                        icon: const Icon(Icons.download),
                        label: const Text('İndir'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isBusy ? null : () => sharePaths(outputPaths),
                        icon: const Icon(Icons.share),
                        label: const Text('Paylaş'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => setState(() => showCompleted = false),
                  child: const Text('Yeni işlem yap'),
                ),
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
                const Text('Tospik Tarayıcı & PDF',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text(
                  'Canlı kamera ile belge tara, 4 köşeden hizala ve PDF olarak kaydet.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: openLiveCameraScanner,
                      icon: const Icon(Icons.photo_camera),
                      label: const Text('Canlı Tara'),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                      ),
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
        const Text('Son İşlemler',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (recent.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Henüz işlem yok. Tarayıcı sekmesinden canlı çekim başlatabilirsin.',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ),
          )
        else
          ...recent.map(
            (item) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => openItem(item),
                leading: Icon(Icons.picture_as_pdf, color: Colors.red.shade700),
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
    final pdfItems =
        processedItems.where((e) => e.ext == 'PDF').toList(growable: false);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: _ScannerModeCard(
                  title: 'Taranan Görseller',
                  subtitle: '${scanPages.length} sayfa',
                  icon: Icons.photo_library_outlined,
                  selected: scannerSubTab == 0,
                  onTap: () => setState(() => scannerSubTab = 0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ScannerModeCard(
                  title: 'Dönüştürülen PDF\'ler',
                  subtitle: '${pdfItems.length} PDF',
                  icon: Icons.picture_as_pdf_outlined,
                  selected: scannerSubTab == 1,
                  onTap: () => setState(() => scannerSubTab = 1),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: scannerSubTab == 1
              ? _buildScannedPdfList(pdfItems)
              : _buildScanEditorBody(),
        ),
      ],
    );
  }

  Widget _buildScannedPdfList(List<ProcessedItem> pdfItems) {
    if (pdfItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.document_scanner_outlined,
                size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            const Text('Dosya bulunamadı',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Başlamak için sağ alttaki + tuşuna dokun.',
                style: TextStyle(color: Colors.grey.shade600)),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: pdfItems.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final item = pdfItems[i];
        return Card(
          child: ListTile(
            onTap: () => _openScanResultSheet(item),
            leading: const Icon(Icons.picture_as_pdf, color: Color(0xFFE53935)),
            title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(_formatDate(item.createdAt)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'PDF aç',
                  icon: const Icon(Icons.open_in_new),
                  onPressed: () => openItem(item),
                ),
                IconButton(
                  tooltip: 'Daha fazla',
                  icon: const Icon(Icons.more_vert),
                  onPressed: () => _openScanResultSheet(item),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildScanEditorBody() {
    if (scanPages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.crop_free_rounded, size: 72, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              const Text('Dosya bulunamadı',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                'Canlı kamera ile sayfa çek veya galeriden görsel ekle.',
                style: TextStyle(color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFE53935),
                ),
                onPressed: openLiveCameraScanner,
                icon: const Icon(Icons.photo_camera),
                label: const Text('Canlı Kamera ile Tara'),
              ),
            ],
          ),
        ),
      );
    }

    final page = scanPages[activeScanIndex.clamp(0, scanPages.length - 1)];
    final filterOptions = const [
      ('original', 'Orijinal'),
      ('document', 'Belge'),
      ('bw', 'Siyah-Beyaz'),
      ('mono', 'Monokrom'),
      ('gray', 'Gri'),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
      children: [
        Row(
          children: [
            Text(
              'Sayfa ${activeScanIndex + 1} / ${scanPages.length}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: openLiveCameraScanner,
              icon: const Icon(Icons.add_a_photo_outlined, size: 18),
              label: const Text('SAYFA EKLE'),
            ),
            IconButton(
              tooltip: 'Resmi sil',
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => confirmDeleteScanPage(activeScanIndex),
            ),
          ],
        ),
        SizedBox(
          height: 68,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: scanPages.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final p = scanPages[idx];
              final sel = idx == activeScanIndex;
              return GestureDetector(
                onTap: () => setState(() => activeScanIndex = idx),
                child: Container(
                  width: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: sel ? const Color(0xFFE53935) : Colors.grey.shade300,
                      width: sel ? 2.5 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.file(File(p.sourcePath), fit: BoxFit.cover),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        AspectRatio(
          aspectRatio: 0.85,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(16),
            ),
            clipBehavior: Clip.antiAlias,
            child: _QuadCropPreview(
              page: page,
              onCornersChanged: (pts) => setState(() => page.corners = pts),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() {
                  page.corners = const [
                    Offset(0.0, 0.0),
                    Offset(1.0, 0.0),
                    Offset(1.0, 1.0),
                    Offset(0.0, 1.0),
                  ];
                }),
                icon: const Icon(Icons.crop_free, size: 18),
                label: const Text('Tam kenarlık'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() {
                  page.corners = const [
                    Offset(0.07, 0.07),
                    Offset(0.93, 0.07),
                    Offset(0.93, 0.93),
                    Offset(0.07, 0.93),
                  ];
                }),
                icon: const Icon(Icons.auto_awesome, size: 18),
                label: const Text('Kenarlık algıla'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Döndür',
              onPressed: () =>
                  setState(() => page.rotateDeg = (page.rotateDeg + 90) % 360),
              icon: const Icon(Icons.rotate_right),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.tune, size: 18),
              label: const Text('Renk Filtresi & Ayar'),
              onPressed: () => _openDocFilterSheet(page),
            ),
            ActionChip(
              avatar: const Icon(Icons.draw, size: 18),
              label: Text(page.signaturePath == null ? 'İmza' : 'İmza ✓'),
              onPressed: () => _attachSignatureToPage(page),
            ),
            ActionChip(
              avatar: const Icon(Icons.branding_watermark, size: 18),
              label: Text(page.watermarkText == null ? 'Filigran' : 'Filigran ✓'),
              onPressed: () => _editPageWatermark(page),
            ),
            ActionChip(
              avatar: const Icon(Icons.text_fields, size: 18),
              label: Text('Metin (${page.textOverlays.length})'),
              onPressed: () => _addTextOverlayToPage(page),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: filterOptions.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final opt = filterOptions[idx];
              return ChoiceChip(
                label: Text(opt.$2),
                selected: page.filter == opt.$1,
                onSelected: (_) => setState(() => page.filter = opt.$1),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text('Kontrast', style: TextStyle(fontSize: 12)),
                    Expanded(
                      child: Slider(
                        min: 0.7,
                        max: 2.0,
                        value: page.contrast,
                        onChanged: (v) => setState(() => page.contrast = v),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    const Text('Parlaklık', style: TextStyle(fontSize: 12)),
                    Expanded(
                      child: Slider(
                        min: -0.4,
                        max: 0.4,
                        value: page.brightness,
                        onChanged: (v) => setState(() => page.brightness = v),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFE53935),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          onPressed: isBusy ? null : exportScannedPagesToPdf,
          icon: const Icon(Icons.picture_as_pdf),
          label: Text('PDF Olarak Kaydet (${scanPages.length} sayfa)'),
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
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                  Flexible(
                    child: Text(
                      profileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.verified, size: 16, color: providerColor),
                ],
              ),
              subtitle: Text(profileEmail),
              trailing: IconButton.filled(
                style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFE53935)),
                icon: const Icon(Icons.edit, color: Colors.white, size: 18),
                onPressed: _openLoginPage,
              ),
            )
          : ListTile(
              onTap: _openLoginPage,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: Colors.grey.shade200,
                child: const Icon(Icons.person, color: Colors.grey, size: 28),
              ),
              title: Text(
                _tr('sign_in_or_up'),
                style: const TextStyle(
                  color: Color(0xFFE53935),
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
    );
  }

  Widget _buildSettingsTab() {
    final activeAppLangName = _ocrLanguages
        .firstWhere(
          (l) => l.code == selectedAppLang,
          orElse: () => (code: 'tr', name: 'Türkçe'),
        )
        .name;
    final activeOcrNames = _ocrLanguages
        .where((l) => selectedOcrLangs.contains(l.code))
        .map((l) => l.name)
        .join(', ');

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
              ListTile(
                leading: const Icon(Icons.workspace_premium_outlined),
                title: Text(_tr('subscription')),
                subtitle: Text(_tr('free')),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openProSheet,
              ),
              const Divider(height: 1),
              Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF37474F),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sınırsız kullanım için Tospik Pro\'yu keşfet',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Gelişmiş tarama, çoklu OCR ve araç seçenekleri',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFFB300),
                        foregroundColor: Colors.black87,
                      ),
                      onPressed: _openProSheet,
                      child: const Text('İncele'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.restore_outlined),
                title: Text(_tr('restore_purchases')),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Geri yüklenecek satın alım bulunamadı.')),
                  );
                },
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
              SwitchListTile(
                secondary: const Icon(Icons.data_saver_on_outlined),
                title: Text(_tr('mobile_data')),
                activeThumbColor: const Color(0xFFE53935),
                value: askBeforeMobileData,
                onChanged: (v) async {
                  setState(() => askBeforeMobileData = v);
                  await _saveSettingsPrefs();
                },
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: Text(_tr('dark_mode')),
                activeThumbColor: const Color(0xFFE53935),
                value: widget.isDarkMode,
                onChanged: (v) async {
                  widget.onDarkModeChanged(v);
                  await _saveSettingsPrefs();
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.language_outlined),
                title: Text(_tr('app_lang')),
                subtitle: Text(activeAppLangName),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openAppLanguageSheet,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.document_scanner_outlined),
                title: Text(_tr('ocr_lang')),
                subtitle:
                    Text(activeOcrNames.isEmpty ? 'Seçilmedi' : activeOcrNames),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openOcrLanguageSheet,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.cleaning_services_outlined),
                title: Text(_tr('clear_cache')),
                subtitle: Text(_tr('clear_cache_sub')),
                onTap: isBusy ? null : clearCache,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SettingsSectionTitle(_tr('more')),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text(_tr('terms')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openLegalModal(
                  title: _tr('terms'),
                  content: _tospikTermsText,
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: Text(_tr('privacy')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openLegalModal(
                  title: _tr('privacy'),
                  content: _tospikPrivacyText,
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.favorite_border),
                title: Text(_tr('about')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openLegalModal(
                  title: _tr('about'),
                  content:
                      'Tospik Tarayıcı & PDF, belge tarama, kenar düzeltme, OCR ve PDF araçlarını tek uygulamada sunan bağımsız bir projedir.',
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(_tr('support')),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openSupportPage,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.share_outlined),
                title: Text(_tr('share_app')),
                trailing: const Icon(Icons.chevron_right),
                onTap: _shareApp,
              ),
            ],
          ),
        ),
        if (isSignedIn) ...[
          const SizedBox(height: 18),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: ListTile(
              leading: const Icon(Icons.logout_rounded, color: Color(0xFFE53935)),
              title: Text(
                _tr('logout'),
                style: const TextStyle(
                  color: Color(0xFFE53935),
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              onTap: _signOut,
            ),
          ),
        ],
        const SizedBox(height: 24),
        const Center(
          child: Column(
            children: [
              Text(
                'TOSPIK PDF',
                style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2),
              ),
              SizedBox(height: 4),
              Text(
                'Sürüm 1.0.0 • Revizyon 2026-12-25',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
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
    final multiPick = selectedTool == 'PDF Birleştir' ||
        selectedTool == 'Resim Sıkıştır' ||
        selectedTool == 'PDF Oluştur';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: 'Araç ara (ör. Sıkıştır, İmzala, OCR)...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onChanged: (v) => setState(() => searchQuery = v),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: categories.map((c) {
            return ChoiceChip(
              label: Text(c),
              selected: toolCategory == c,
              onSelected: (_) => setState(() => toolCategory = c),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: visibleTools.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.96,
          ),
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
                  color: isSelected
                      ? tool.color.withValues(alpha: 0.08)
                      : Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? tool.color : Colors.grey.shade300,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: tool.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(tool.icon, color: tool.color, size: 25),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tool.shortLabel,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.2,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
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
                  ChoiceChip(
                    label: const Text('Düşük'),
                    selected: compressLevel == 'low',
                    onSelected: (_) => setState(() => compressLevel = 'low'),
                  ),
                  ChoiceChip(
                    label: const Text('Orta'),
                    selected: compressLevel == 'medium',
                    onSelected: (_) => setState(() => compressLevel = 'medium'),
                  ),
                  ChoiceChip(
                    label: const Text('Yüksek'),
                    selected: compressLevel == 'high',
                    onSelected: (_) => setState(() => compressLevel = 'high'),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (selectedTool == 'PDF İmzala') ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: OutlinedButton.icon(
                onPressed: isBusy ? null : openSignaturePad,
                icon: const Icon(Icons.gesture),
                label: Text(signaturePngPath == null
                    ? 'İmza Çiz'
                    : 'İmzayı Yeniden Çiz (Hazır)'),
              ),
            ),
          ),
        ],
        if (selectedTool == 'PDF Oluştur') ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    controller: _createTitleController,
                    decoration: const InputDecoration(
                        labelText: 'Belge başlığı', border: OutlineInputBorder()),
                    onChanged: (v) => createPdfTitle = v,
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _createBodyController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                        labelText: 'Metin', border: OutlineInputBorder()),
                    onChanged: (v) => createPdfBody = v,
                  ),
                ],
              ),
            ),
          ),
        ],
        if (selectedTool == 'PDF Ayır') ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _splitController,
                decoration: const InputDecoration(
                    labelText: 'Sayfa aralığı (ör. 1-2)',
                    border: OutlineInputBorder()),
                onChanged: (v) => splitRange = v,
              ),
            ),
          ),
        ],
        if (selectedTool == 'Sayfa Numaraları') ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Alt Orta'),
                    selected: pageNumberPosition == 'bottom_center',
                    onSelected: (_) =>
                        setState(() => pageNumberPosition = 'bottom_center'),
                  ),
                  ChoiceChip(
                    label: const Text('Alt Sağ'),
                    selected: pageNumberPosition == 'bottom_right',
                    onSelected: (_) =>
                        setState(() => pageNumberPosition = 'bottom_right'),
                  ),
                  ChoiceChip(
                    label: const Text('Üst Orta'),
                    selected: pageNumberPosition == 'top_center',
                    onSelected: (_) =>
                        setState(() => pageNumberPosition = 'top_center'),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (selectedTool == 'Filigran') ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _watermarkController,
                decoration: const InputDecoration(
                    labelText: 'Filigran metni', border: OutlineInputBorder()),
                onChanged: (v) => watermarkText = v,
              ),
            ),
          ),
        ],
        if (selectedTool == 'PDF Döndür') ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final deg in [90, 180, 270])
                    ChoiceChip(
                      label: Text('$deg°'),
                      selected: rotateDegrees == deg,
                      onSelected: (_) => setState(() => rotateDegrees = deg),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (selectedTool == 'Resim Sıkıştır') ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('JPEG Kalitesi: %$imageQuality'),
                  Slider(
                    min: 30,
                    max: 95,
                    divisions: 13,
                    value: imageQuality.toDouble(),
                    onChanged: (v) => setState(() => imageQuality = v.round()),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: isBusy ? null : pickFileNative,
          icon: const Icon(Icons.folder_open),
          label: Text(multiPick ? 'Dosyaları Seç' : 'Dosya Seç'),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: isBusy ? null : startFlow,
          icon: const Icon(Icons.auto_fix_high),
          label: Text('Başlat: $selectedTool'),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: (!isBusy && hasOutput) ? () => savePaths(outputPaths) : null,
                icon: const Icon(Icons.download),
                label: const Text('İndir'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: (!isBusy && hasOutput) ? () => sharePaths(outputPaths) : null,
                icon: const Icon(Icons.share),
                label: const Text('Paylaş'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(statusMessage, style: const TextStyle(fontSize: 14)),
          ),
        ),
      ],
    );
  }

  Widget _buildFilesTab() {
    final filters = ['Tümü', 'DOCX', 'PDF', 'JPG', 'TXT'];
    final filtered = filesFilter == 'Tümü'
        ? processedItems
        : processedItems.where((e) => e.ext == filesFilter).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  children: filters
                      .map((f) => ChoiceChip(
                            label: Text(f),
                            selected: filesFilter == f,
                            onSelected: (_) => setState(() => filesFilter = f),
                          ))
                      .toList(),
                ),
              ),
              IconButton(
                tooltip: gridViewFiles ? 'Liste görünümü' : 'Izgara görünümü',
                icon: Icon(gridViewFiles ? Icons.view_list : Icons.grid_view),
                onPressed: () => setState(() => gridViewFiles = !gridViewFiles),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text('Henüz dönüştürülmüş dosya yok.',
                      style: TextStyle(color: Colors.grey.shade600)),
                )
              : gridViewFiles
                  ? GridView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.15,
                      ),
                      itemBuilder: (context, i) {
                        final item = filtered[i];
                        return Card(
                          child: InkWell(
                            onTap: () => item.ext == 'PDF'
                                ? _openScanResultSheet(item)
                                : openItem(item),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.insert_drive_file,
                                      size: 36, color: Color(0xFFE53935)),
                                  const SizedBox(height: 8),
                                  Text(item.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center),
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
                            onTap: () => item.ext == 'PDF'
                                ? _openScanResultSheet(item)
                                : openItem(item),
                            leading: CircleAvatar(
                              backgroundColor:
                                  const Color(0xFFE53935).withValues(alpha: 0.12),
                              child: Text(item.ext,
                                  style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFE53935))),
                            ),
                            title: Text(item.name,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle:
                                Text('${item.tool} • ${_formatDate(item.createdAt)}'),
                            trailing: PopupMenuButton<String>(
                              onSelected: (v) {
                                if (v == 'open') openItem(item);
                                if (v == 'sheet') _openScanResultSheet(item);
                                if (v == 'save') savePaths([item.path]);
                                if (v == 'share') sharePaths([item.path]);
                                if (v == 'remove') {
                                  setState(() => processedItems.remove(item));
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'open', child: Text('Aç')),
                                PopupMenuItem(
                                    value: 'sheet',
                                    child: Text('Sonuç Menüsü / OCR')),
                                PopupMenuItem(value: 'save', child: Text('İndir')),
                                PopupMenuItem(value: 'share', child: Text('Paylaş')),
                                PopupMenuItem(
                                    value: 'remove', child: Text('Listeden kaldır')),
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

    final showFab =
        !showProcessing && !showCompleted && (currentTab == 3 || currentTab == 1);

    return Scaffold(
      appBar: AppBar(
        title: Text(showProcessing || showCompleted ? 'Tospik PDF' : appTitle),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: _tr('clear_cache'),
            onPressed: isBusy ? null : clearCache,
            icon: const Icon(Icons.cleaning_services_outlined),
          ),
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
                  FloatingActionButton.extended(
                    heroTag: 'cam_fab',
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black87,
                    onPressed: openLiveCameraScanner,
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Kamera'),
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton.extended(
                    heroTag: 'gal_fab',
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black87,
                    onPressed: pickGalleryForScanner,
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galeri'),
                  ),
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
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home),
                  label: _tr('home'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.folder_outlined),
                  selectedIcon: const Icon(Icons.folder),
                  label: _tr('files'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.build_outlined),
                  selectedIcon: const Icon(Icons.build),
                  label: _tr('tools'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.crop_free),
                  selectedIcon: const Icon(Icons.document_scanner),
                  label: _tr('scanner'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.settings_outlined),
                  selectedIcon: const Icon(Icons.settings),
                  label: _tr('settings'),
                ),
              ],
            ),
    );
  }
}

class _DocFilterSheet extends StatefulWidget {
  final ScannedPageEdit initial;
  final ValueChanged<ScannedPageEdit> onApply;

  const _DocFilterSheet({
    required this.initial,
    required this.onApply,
  });

  @override
  State<_DocFilterSheet> createState() => _DocFilterSheetState();
}

class _DocFilterSheetState extends State<_DocFilterSheet> {
  late ScanColorFilter _filter;
  late double _contrast;
  late double _brightness;

  @override
  void initState() {
    super.initState();
    _filter = widget.initial.filter;
    _contrast = widget.initial.contrast;
    _brightness = widget.initial.brightness;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Renk filtresi',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            const SizedBox(height: 12),
            Row(
              children: [
                const SizedBox(width: 78, child: Text('Kontrast')),
                Expanded(
                  child: Slider(
                    min: 0.5,
                    max: 2.2,
                    value: _contrast,
                    onChanged: (v) => setState(() => _contrast = v),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                const SizedBox(width: 78, child: Text('Parlaklık')),
                Expanded(
                  child: Slider(
                    min: -0.4,
                    max: 0.4,
                    value: _brightness,
                    onChanged: (v) => setState(() => _brightness = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ScanColorFilter.values.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final f = ScanColorFilter.values[i];
                  final selected = f == _filter;
                  return InkWell(
                    onTap: () => setState(() => _filter = f),
                    child: Container(
                      width: 86,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFFE53935)
                              : Colors.grey.shade300,
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.auto_awesome,
                              color: selected
                                  ? const Color(0xFFE53935)
                                  : Colors.grey),
                          const SizedBox(height: 4),
                          Text(f.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
                IconButton(
                  icon: const Icon(Icons.check, color: Color(0xFFE53935)),
                  onPressed: () {
                    widget.onApply(
                      widget.initial.copyWith(
                        filter: _filter,
                        contrast: _contrast,
                        brightness: _brightness,
                      ),
                    );
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanResultSheet extends StatefulWidget {
  final String initialPdfPath;
  final String initialName;
  final MethodChannel channel;
  final void Function(String newPath, String newName)? onRenamed;

  const _ScanResultSheet({
    required this.initialPdfPath,
    required this.initialName,
    required this.channel,
    this.onRenamed,
  });

  @override
  State<_ScanResultSheet> createState() => _ScanResultSheetState();
}

class _ScanResultSheetState extends State<_ScanResultSheet> {
  late String _pdfPath;
  late String _docName;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _pdfPath = widget.initialPdfPath;
    _docName = widget.initialName;
  }

  Future<void> _rename() async {
    final ctrl = TextEditingController(text: _docName);
    final next = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yeniden adlandır'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Belge adı'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (next == null || next.isEmpty) return;

    final file = File(_pdfPath);
    if (!await file.exists()) return;
    final clean = next.toLowerCase().endsWith('.pdf') ? next : '$next.pdf';
    final target = File('${file.parent.path}/$clean');
    final renamed = await file.rename(target.path);
    setState(() {
      _pdfPath = renamed.path;
      _docName = clean;
    });
    widget.onRenamed?.call(renamed.path, clean);
  }

  Future<void> _ocrToText() async {
    setState(() => _busy = true);
    try {
      final res = await widget.channel.invokeMapMethod<String, dynamic>(
        'ocrPdfExtract',
        {'cachedPath': _pdfPath, 'sourceName': _docName},
      );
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
                const Text('Image to Text (OCR)',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: SingleChildScrollView(
                    child: SelectableText(text.isEmpty ? 'Metin bulunamadı.' : text),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: text));
                    Navigator.pop(ctx);
                  },
                  child: const Text('Metni Kopyala'),
                ),
              ],
            ),
          ),
        ),
      );
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('OCR hatası: ${e.message ?? e.code}')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_docName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            if (_busy)
              const Padding(
                padding: EdgeInsets.all(8),
                child: LinearProgressIndicator(),
              ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
              spacing: 12,
              runSpacing: 12,
              children: [
                _ResultActionBtn(
                  icon: Icons.picture_as_pdf,
                  label: 'PDF aç',
                  onTap: () => widget.channel.invokeMethod('openFile', {
                    'sourcePath': _pdfPath,
                    'mimeType': 'application/pdf',
                  }),
                ),
                _ResultActionBtn(
                  icon: Icons.share,
                  label: 'Paylaş',
                  onTap: () => widget.channel.invokeMethod('shareFile', {
                    'sourcePath': _pdfPath,
                    'mimeType': 'application/pdf',
                  }),
                ),
                _ResultActionBtn(
                  icon: Icons.save,
                  label: 'Kaydet',
                  onTap: () => widget.channel.invokeMethod('saveFile', {
                    'sourcePath': _pdfPath,
                    'fileName': _docName,
                    'mimeType': 'application/pdf',
                  }),
                ),
                _ResultActionBtn(
                  icon: Icons.text_snippet,
                  label: 'Image to Text',
                  onTap: _ocrToText,
                ),
                _ResultActionBtn(
                  icon: Icons.edit,
                  label: 'Yeniden adla',
                  onTap: _rename,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ResultActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 84,
        child: Column(
          children: [
            CircleAvatar(child: Icon(icon)),
            const SizedBox(height: 4),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _LoginPage extends StatelessWidget {
  final MethodChannel channel;
  final String currentName;
  final String currentEmail;

  const _LoginPage({
    required this.channel,
    required this.currentName,
    required this.currentEmail,
  });

  Future<void> _signInWithGoogle(BuildContext context) async {
    try {
      final res =
          await channel.invokeMapMethod<String, dynamic>('selectGoogleAccount');
      final email = (res?['email'] as String?)?.trim();
      final name = (res?['name'] as String?)?.trim();
      if (email != null && email.isNotEmpty && context.mounted) {
        Navigator.pop<_AuthResult>(context, (
          name: (name == null || name.isEmpty) ? email.split('@').first : name,
          email: email,
          provider: 'google',
        ));
        return;
      }
    } on PlatformException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Google hesabı alınamadı: ${e.message ?? e.code}')),
        );
      }
      return;
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Google hesabı seçilmedi.')),
      );
    }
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
              const Row(
                children: [
                  Icon(Icons.facebook, color: Color(0xFF1877F2), size: 32),
                  SizedBox(width: 8),
                  Icon(Icons.sync_alt, size: 20),
                  SizedBox(width: 8),
                  Icon(Icons.picture_as_pdf_rounded,
                      color: Color(0xFFE53935), size: 32),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Tospik PDF şunlara erişim istiyor:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              const Text('• Adın ve profil resmin'),
              const Text('• E-posta adresine'),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1877F2),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Facebook Hesabıyla Devam Et'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('İptal'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (approved == true && context.mounted) {
      Navigator.pop<_AuthResult>(context, (
        name: currentName == 'Yerel Kullanıcı' ? 'Facebook Kullanıcısı' : currentName,
        email: currentEmail == 'cihaz-ici@tospik.app'
            ? 'facebook@tospik.app'
            : currentEmail,
        provider: 'facebook',
      ));
    }
  }

  Future<void> _signInWithSso(BuildContext context) async {
    final ctrl = TextEditingController();
    final domain = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kurumsal SSO Girişi'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Kurum e-postası veya alan adı',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE53935)),
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Devam Et'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (domain != null && domain.isNotEmpty && context.mounted) {
      Navigator.pop<_AuthResult>(context, (
        name: domain.contains('@') ? domain.split('@').first : domain,
        email: domain.contains('@') ? domain : 'sso@$domain',
        provider: 'sso',
      ));
    }
  }

  Future<void> _showRegisterPage(
    BuildContext context, {
    String initialEmail = '',
  }) async {
    final result = await Navigator.push<_AuthResult>(
      context,
      MaterialPageRoute(
        builder: (_) => _RegisterAccountPage(
          currentName: currentName == 'Yerel Kullanıcı' ? '' : currentName,
          currentEmail: initialEmail.isNotEmpty
              ? initialEmail
              : (currentEmail == 'cihaz-ici@tospik.app' ? '' : currentEmail),
        ),
      ),
    );
    if (result != null && context.mounted) {
      Navigator.pop<_AuthResult>(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.close, size: 28),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.grey.shade300),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.picture_as_pdf_rounded,
                        color: Color(0xFFE53935), size: 38),
                    SizedBox(height: 2),
                    Text(
                      'TOSPIK\nPDF',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                        height: 1.05,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Belge yönetimini basitleştir',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 28),
              _AuthProviderButton(
                label: 'Google',
                icon: Icons.g_mobiledata_rounded,
                iconColor: const Color(0xFF4285F4),
                onTap: () => _signInWithGoogle(context),
              ),
              const SizedBox(height: 12),
              _AuthProviderButton(
                label: 'Facebook',
                icon: Icons.facebook,
                iconColor: const Color(0xFF1877F2),
                onTap: () => _signInWithFacebook(context),
              ),
              const SizedBox(height: 12),
              _AuthProviderButton(
                label: 'SSO',
                icon: Icons.vpn_key_outlined,
                iconColor: Colors.black87,
                onTap: () => _signInWithSso(context),
              ),
              const SizedBox(height: 26),
              TextButton(
                onPressed: () => _showRegisterPage(context),
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 14.5,
                      color: Theme.of(context).textTheme.bodyMedium?.color,
                    ),
                    children: const [
                      TextSpan(
                        text: 'Oturum aç',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextSpan(text: ' veya '),
                      TextSpan(
                        text: 'Kaydol',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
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

  const _RegisterAccountPage({
    required this.currentName,
    required this.currentEmail,
  });

  @override
  State<_RegisterAccountPage> createState() => _RegisterAccountPageState();
}

class _RegisterAccountPageState extends State<_RegisterAccountPage> {
  late final TextEditingController _nameCtrl =
      TextEditingController(text: widget.currentName);
  late final TextEditingController _emailCtrl =
      TextEditingController(text: widget.currentEmail);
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen e-posta adresini girin.')),
      );
      return;
    }
    if (!_loginMode &&
        _passCtrl.text.isNotEmpty &&
        _pass2Ctrl.text.isNotEmpty &&
        _passCtrl.text != _pass2Ctrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Şifreler eşleşmiyor.')),
      );
      return;
    }
    final name = _nameCtrl.text.trim();
    Navigator.pop<_AuthResult>(context, (
      name: name.isEmpty ? email.split('@').first : name,
      email: email,
      provider: 'email',
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        children: [
          Text(
            _loginMode ? 'Giriş yap' : 'Hesabını oluştur',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 28),
          if (!_loginMode) ...[
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'İsim',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
          ],
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'E-posta',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _passCtrl,
            obscureText: _obscure1,
            decoration: InputDecoration(
              labelText: 'Şifre',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: Icon(_obscure1 ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _obscure1 = !_obscure1),
              ),
            ),
          ),
          if (!_loginMode) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _pass2Ctrl,
              obscureText: _obscure2,
              decoration: InputDecoration(
                labelText: 'Şifreyi tekrar',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(_obscure2 ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _obscure2 = !_obscure2),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFE53935),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28)),
              ),
              onPressed: _submit,
              child: Text(
                _loginMode ? 'Giriş yap' : 'Kaydol',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Devam ettiğinde Kullanım Şart ve Koşullarımızı kabul etmiş olursun. Ayrıca, Gizlilik Politikamıza bakabilirsin.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 22),
          TextButton(
            onPressed: () => setState(() => _loginMode = !_loginMode),
            child: Text(
              _loginMode
                  ? 'Hesabın yok mu? Kaydol'
                  : 'Zaten hesabın var mı? Giriş yap',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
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

  const _AuthProviderButton({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          side: BorderSide(color: Colors.grey.shade300),
        ),
        onPressed: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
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

  const _SupportFormPage({
    required this.channel,
    required this.defaultName,
    required this.defaultEmail,
  });

  @override
  State<_SupportFormPage> createState() => _SupportFormPageState();
}

class _SupportFormPageState extends State<_SupportFormPage> {
  late final TextEditingController _nameCtrl =
      TextEditingController(text: widget.defaultName);
  late final TextEditingController _emailCtrl =
      TextEditingController(text: widget.defaultEmail);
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen mesaj alanını doldurun.')),
      );
      return;
    }

    final subject = 'Tospik PDF - $_topic';
    final body = 'İsim: $name\nE-posta: $email\nKonu: $_topic\n\n$msg';

    try {
      await widget.channel.invokeMethod<void>('openMailTo', {
        'to': 'mazlovgs@gmail.com',
        'subject': subject,
        'body': body,
      });
    } catch (_) {
      await Clipboard.setData(
        ClipboardData(text: 'Alıcı: mazlovgs@gmail.com\nKonu: $subject\n\n$body'),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('E-posta bilgileri mazlovgs@gmail.com için panoya kopyalandı.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final topics = const [
      'Genel bilgi / İletişim',
      'Bize özellik tavsiye et',
      'Problem bildir',
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Yardım / İletişim')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'İsim',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'E-posta',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'BİR KONU SEÇ...',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 6),
          for (final t in topics)
            RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              activeColor: const Color(0xFFE53935),
              title: Text(t),
              value: t,
              groupValue: _topic,
              onChanged: (v) {
                if (v != null) setState(() => _topic = v);
              },
            ),
          const SizedBox(height: 10),
          TextField(
            controller: _msgCtrl,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Mesaj',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFE53935),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _sendSupportMail,
              child: const Text(
                'Gönder',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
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
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: const Color(0xFFE53935),
            ),
      ),
    );
  }
}

class _ProFeatureItem extends StatelessWidget {
  final String text;
  const _ProFeatureItem({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          const Icon(Icons.check_circle, size: 18, color: Color(0xFF2E7D32)),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5))),
        ],
      ),
    );
  }
}

class _PlanOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String priceText;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  const _PlanOptionCard({
    required this.title,
    required this.subtitle,
    required this.priceText,
    this.badge,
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
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFFFFB300) : Colors.grey.shade300,
            width: selected ? 2 : 1,
          ),
        ),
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
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2E7D32),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badge!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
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
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? const Color(0xFFFFB300) : Colors.grey,
            ),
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
"Kişisel veri", tanımlanmış veya tanımlanabilir bir bireyle ilgili adınız, soyadınız, e-posta adresiniz veya imzanız gibi her türlü bilgi anlamına gelir.
Bu gizlilik politikası hakkında sorularınız veya talepleriniz için bizimle iletişime geçebilirsiniz:
E-posta: mazlovgs@gmail.com

3. İşlediğimiz veriler ve içerik güvenliği
Doğrudan sağladığınız bilgiler (ör. iletişim formu, profil bilgileri) ve hizmet kullanımı sırasında oluşan geçici veriler işlenir. Dosyalarınızın içeriğine yalnızca istediğiniz işlemi gerçekleştirmek amacıyla erişilir.
Tospik PDF, içeriğinizi kendi veya üçüncü taraf yapay zeka modellerini eğitmek ya da geliştirmek için kullanmaz.

4. İşleme amaçları
• Tarama, dönüştürme, birleştirme, bölme, imzalama ve OCR hizmetlerini sunmak
• Soru, öneri ve teknik destek taleplerinizi yanıtlamak
• Yasal yükümlülüklere uymak

5. Saklama ve önbellek
Geçici tarama, imza ve çıktı dosyaları cihazınızda tutulur ve istediğiniz zaman Ayarlar > Önbelleği Temizle üzerinden silinebilir.

6. Haklarınız
Verilerinize erişim, düzeltme, silme ve itiraz haklarınızı kullanmak için mazlovgs@gmail.com adresine e-posta gönderebilirsiniz.

7. Reşit olmayanların gizliliği
Hizmetlerimiz ebeveyn, vasi veya eğitim kurumu gözetimi olmadan reşit olmayanlar tarafından kullanılmamalıdır.

8. Değişiklikler
Yasalar veya uygulama özelliklerindeki güncellemeler doğrultusunda bu politika revize edilebilir.
''';

const String _tospikTermsText = '''
Kanunlar ve Gizlilik — Tospik PDF Şartlar ve Koşullar
Son revizyon: 25 Aralık 2026

1. Verilerimiz ve İletişim
Tospik PDF uygulaması ("Tospik PDF" veya "biz"), belge tarama, PDF dönüştürme, düzenleme ve OCR araçlarını sunar.
İletişim: mazlovgs@gmail.com

2. Kapsam
Uygulamayı ve sunulan araçları kullanarak işbu Şartlar ve Koşulları ve Gizlilik Politikasını kabul etmiş olursunuz. Hizmetler yalnızca yasal amaçlarla ve üçüncü kişilerin haklarını ihlal etmeyecek şekilde kullanılabilir.

3. Kısıtlı Kullanım Lisansı
Tospik PDF, size münhasır olmayan, devredilemez ve geri alınabilir bir kullanım lisansı verir. Uygulamanın kaynak kodunu değiştirme, tersine mühendislik yapma veya izinsiz dağıtma yasaktır.

4. Kullanıcı Hesapları ve İçerik
Hesabınızın güvenliğinden ve işlediğiniz belgelerin yedeklenmesinden siz sorumlusunuz. İşlenen içerik üzerindeki tüm fikri mülkiyet hakları size aittir.

5. Yerel İşleme ve Sorumluluk
Tospik PDF araçları öncelikli olarak cihazınızda yerel çalışır; hizmetler "olduğu gibi" sunulur. Cihazınızda yerel olarak saklanan dosyaların kaybından veya üçüncü taraf paylaşım platformlarının politikalarından Tospik PDF sorumlu değildir.

6. Ücretler ve Abonelikler
Varsa uygulama mağazası (Google Play / App Store) üzerinden yapılan abonelikler ve iade süreçleri ilgili platformun şartlarına tabidir.

7. Değişiklikler
Bu Şartlar ve Koşullar gerektiğinde güncellenebilir. Güncellemeden sonra uygulamayı kullanmaya devam etmeniz değişiklikleri kabul ettiğiniz anlamına gelir.
''';

class _ScannerModeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ScannerModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFFE53935) : Colors.grey.shade300,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? const Color(0xFFE53935) : Colors.grey),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 12.5)),
                  Text(subtitle,
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuadCropPreview extends StatefulWidget {
  final ScanPageDraft page;
  final ValueChanged<List<Offset>> onCornersChanged;

  const _QuadCropPreview({
    required this.page,
    required this.onCornersChanged,
  });

  @override
  State<_QuadCropPreview> createState() => _QuadCropPreviewState();
}

class _QuadCropPreviewState extends State<_QuadCropPreview> {
  int? _draggingIndex;

  List<double> _matrixForFilter(String filter) {
    switch (filter) {
      case 'gray':
        return const <double>[
          0.299, 0.587, 0.114, 0.0, 0.0,
          0.299, 0.587, 0.114, 0.0, 0.0,
          0.299, 0.587, 0.114, 0.0, 0.0,
          0.0, 0.0, 0.0, 1.0, 0.0,
        ];
      case 'bw':
        return const <double>[
          1.8, 1.8, 1.8, 0.0, -340.0,
          1.8, 1.8, 1.8, 0.0, -340.0,
          1.8, 1.8, 1.8, 0.0, -340.0,
          0.0, 0.0, 0.0, 1.0, 0.0,
        ];
      case 'mono':
        return const <double>[
          2.6, 2.6, 2.6, 0.0, -520.0,
          2.6, 2.6, 2.6, 0.0, -520.0,
          2.6, 2.6, 2.6, 0.0, -520.0,
          0.0, 0.0, 0.0, 1.0, 0.0,
        ];
      case 'document':
        return const <double>[
          1.35, 0.0, 0.0, 0.0, 14.0,
          0.0, 1.35, 0.0, 0.0, 14.0,
          0.0, 0.0, 1.35, 0.0, 14.0,
          0.0, 0.0, 0.0, 1.0, 0.0,
        ];
      default:
        return const <double>[
          1.0, 0.0, 0.0, 0.0, 0.0,
          0.0, 1.0, 0.0, 0.0, 0.0,
          0.0, 0.0, 1.0, 0.0, 0.0,
          0.0, 0.0, 0.0, 1.0, 0.0,
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.page.contrast;
    final b = widget.page.brightness * 255.0;
    final base = _matrixForFilter(widget.page.filter);
    final adj = <double>[
      base[0] * c, base[1] * c, base[2] * c, base[3], base[4] + b,
      base[5] * c, base[6] * c, base[7] * c, base[8], base[9] + b,
      base[10] * c, base[11] * c, base[12] * c, base[13], base[14] + b,
      0.0, 0.0, 0.0, 1.0, 0.0,
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final pts = widget.page.corners;

        return GestureDetector(
          onPanStart: (d) {
            final pos = d.localPosition;
            var best = 0;
            var bestDist = double.infinity;
            for (var i = 0; i < pts.length; i++) {
              final p = Offset(pts[i].dx * w, pts[i].dy * h);
              final dist = (p - pos).distance;
              if (dist < bestDist) {
                bestDist = dist;
                best = i;
              }
            }
            if (bestDist < 48) _draggingIndex = best;
          },
          onPanUpdate: (d) {
            final idx = _draggingIndex;
            if (idx == null) return;
            final next = List<Offset>.from(pts);
            next[idx] = Offset(
              (d.localPosition.dx / w).clamp(0.0, 1.0),
              (d.localPosition.dy / h).clamp(0.0, 1.0),
            );
            widget.onCornersChanged(next);
          },
          onPanEnd: (_) => _draggingIndex = null,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RotatedBox(
                quarterTurns: (widget.page.rotateDeg ~/ 90) % 4,
                child: ColorFiltered(
                  colorFilter: ColorFilter.matrix(adj),
                  child: Image.file(
                    File(widget.page.sourcePath),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              if (widget.page.watermarkText != null &&
                  widget.page.watermarkText!.isNotEmpty)
                IgnorePointer(
                  child: Center(
                    child: Transform.rotate(
                      angle: -0.35,
                      child: Text(
                        widget.page.watermarkText!,
                        style: TextStyle(
                          color: Colors.red.withValues(alpha: 0.25),
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                        ),
                      ),
                    ),
                  ),
                ),
              ...widget.page.textOverlays.map(
                (t) => Positioned(
                  left: t.normalizedPos.dx * w,
                  top: t.normalizedPos.dy * h,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      t.text,
                      style: TextStyle(
                        color: t.color,
                        fontSize: t.fontSize,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.page.signaturePath != null &&
                  widget.page.signaturePath!.isNotEmpty)
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: Image.file(
                    File(widget.page.signaturePath!),
                    width: 110,
                    height: 52,
                    fit: BoxFit.contain,
                  ),
                ),
              CustomPaint(painter: _QuadOverlayPainter(pts)),
            ],
          ),
        );
      },
    );
  }
}

class _QuadOverlayPainter extends CustomPainter {
  final List<Offset> corners;
  const _QuadOverlayPainter(this.corners);

  @override
  void paint(Canvas canvas, Size size) {
    if (corners.length != 4) return;
    final pts =
        corners.map((c) => Offset(c.dx * size.width, c.dy * size.height)).toList();
    final path = Path()
      ..moveTo(pts[0].dx, pts[0].dy)
      ..lineTo(pts[1].dx, pts[1].dy)
      ..lineTo(pts[2].dx, pts[2].dy)
      ..lineTo(pts[3].dx, pts[3].dy)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF2196F3)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );

    for (final p in pts) {
      canvas.drawCircle(p, 11, Paint()..color = const Color(0xFF2196F3));
      canvas.drawCircle(p, 5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _QuadOverlayPainter oldDelegate) => true;
}

class _LiveCameraScannerPage extends StatefulWidget {
  final MethodChannel channel;
  const _LiveCameraScannerPage({required this.channel});

  @override
  State<_LiveCameraScannerPage> createState() => _LiveCameraScannerPageState();
}

class _LiveCameraScannerPageState extends State<_LiveCameraScannerPage> {
  bool _capturing = false;
  String? _error;

  Future<void> _capture() async {
    if (_capturing) return;
    setState(() {
      _capturing = true;
      _error = null;
    });
    try {
      final path =
          await widget.channel.invokeMethod<String>('captureLiveCameraFrame');
      if (!mounted) return;
      if (path != null && path.isNotEmpty) {
        Navigator.pop(context, path);
      } else {
        setState(() {
          _capturing = false;
          _error = 'Kare yakalanamadı.';
        });
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _capturing = false;
        _error = e.message ?? e.code;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Canlı Kamera Tarayıcı'),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const AndroidView(viewType: 'tospik/camerax_preview'),
          IgnorePointer(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white70, width: 2),
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          if (_error != null)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Material(
                color: Colors.red.shade700,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(_error!, style: const TextStyle(color: Colors.white)),
                ),
              ),
            ),
          Positioned(
            bottom: 32,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: _capturing ? null : _capture,
                child: Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 5),
                    color: _capturing ? Colors.grey : const Color(0xFFE53935),
                  ),
                  child: _capturing
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(color: Colors.white),
                        )
                      : const Icon(Icons.camera_alt, color: Colors.white, size: 34),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanSaveConfig {
  final String docName;
  const _ScanSaveConfig(this.docName);
}

class _ScanSaveDialog extends StatefulWidget {
  final String defaultName;
  const _ScanSaveDialog({required this.defaultName});

  @override
  State<_ScanSaveDialog> createState() => _ScanSaveDialogState();
}

class _ScanSaveDialogState extends State<_ScanSaveDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.defaultName);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tarama tamamlandı'),
      content: TextField(
        controller: _ctrl,
        decoration: const InputDecoration(
          labelText: 'Belge adı',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        FilledButton(
          onPressed: () {
            final name = _ctrl.text.trim();
            Navigator.pop(
              context,
              _ScanSaveConfig(name.isEmpty ? widget.defaultName : name),
            );
          },
          child: const Text('PDF olarak kaydet'),
        ),
      ],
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
    final paint = Paint()
      ..color = const Color(0xFF102A43)
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final box = _padKey.currentContext?.findRenderObject() as RenderBox?;
    final sx = box != null && box.size.width > 0 ? w / box.size.width : 1.0;
    final sy = box != null && box.size.height > 0 ? h / box.size.height : 1.0;

    for (final stroke in _strokes) {
      if (stroke.length == 1) {
        canvas.drawCircle(
          Offset(stroke.first.dx * sx, stroke.first.dy * sy),
          2.5,
          paint..style = PaintingStyle.fill,
        );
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
          decoration: BoxDecoration(
            color: const Color(0xFFFDFEFE),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade400),
          ),
          child: GestureDetector(
            onPanStart: (d) => setState(() => _strokes.add([d.localPosition])),
            onPanUpdate: (d) => setState(() => _strokes.last.add(d.localPosition)),
            child: CustomPaint(
              painter: _SignaturePainter(_strokes),
              size: Size.infinite,
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => setState(() => _strokes.clear()),
          child: const Text('Temizle'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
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
    final paint = Paint()
      ..color = const Color(0xFF102A43)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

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
      final paint = Paint()
        ..color = p.color.withValues(alpha: opacity)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(progress * p.spin);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
