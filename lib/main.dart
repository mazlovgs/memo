import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const TospikPdfApp());
}

class TospikPdfApp extends StatelessWidget {
  const TospikPdfApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tospik PDF Dönüştürücü',
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
      ),
      home: const ConverterHomePage(),
    );
  }
}

class ToolSpec {
  final String id;
  final String label;
  final String shortLabel;
  final IconData icon;
  final Color color;
  final String category; // PDF, Dönüştür, Görsel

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

class ConverterHomePage extends StatefulWidget {
  const ConverterHomePage({super.key});

  @override
  State<ConverterHomePage> createState() => _ConverterHomePageState();
}

class _ConverterHomePageState extends State<ConverterHomePage>
    with SingleTickerProviderStateMixin {
  static const MethodChannel _channel = MethodChannel('tospik/saf_picker');

  int currentTab = 0; // 0: Araçlar, 1: Dosyalar
  String selectedTool = 'Belge Tara';
  String toolCategory = 'Tümü';
  String searchQuery = '';
  int rotateDegrees = 90;
  int imageQuality = 75;
  String compressLevel = 'medium'; // low, medium, high
  String scanFilter = 'document'; // document, grayscale, color
  String splitRange = '1-2';
  String pageNumberPosition = 'bottom_center';
  String watermarkText = 'TOSPİK';
  String createPdfTitle = 'Tospik Belge';
  String createPdfBody = '';
  String? signaturePngPath;
  String? lastOcrText;
  String filesFilter = 'Tümü';

  final TextEditingController _splitController = TextEditingController(text: '1-2');
  final TextEditingController _watermarkController = TextEditingController(text: 'TOSPİK');
  final TextEditingController _createTitleController =
      TextEditingController(text: 'Tospik Belge');
  final TextEditingController _createBodyController = TextEditingController();

  List<String> selectedUris = [];
  List<String> scannedPaths = [];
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
  String statusMessage = 'Bir araç seç, dosya al ve dönüştür.';
  Timer? _progressTimer;

  late final AnimationController _confettiController;
  late final List<_ConfettiParticle> _particles;

  final List<ToolSpec> tools = const [
    ToolSpec(
      id: 'Belge Tara',
      label: 'Belge Tara',
      shortLabel: 'Belge\nTara',
      icon: Icons.document_scanner_outlined,
      color: Color(0xFF00695C),
      category: 'Görsel',
    ),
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
      shortLabel: 'TXT Dışa\nAktar',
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
            processingStage = 'Düzen ve içerik işleniyor...';
          } else {
            processingStage = 'Dosya paketleniyor...';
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
    if (tool == 'JPG -> PDF' || tool == 'Resim Sıkıştır' || tool == 'Belge Tara') {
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

  Future<void> captureScanPage() async {
    if (isBusy) return;
    setState(() => isBusy = true);
    try {
      final path = await _channel.invokeMethod<String>('captureScanPhoto');
      if (!mounted) return;
      if (path == null || path.isEmpty) {
        setState(() {
          isBusy = false;
          statusMessage = 'Kamera çekimi iptal edildi.';
        });
        return;
      }
      setState(() {
        scannedPaths = [...scannedPaths, path];
        outputPaths = [];
        isBusy = false;
        statusMessage = '${scannedPaths.length} taranmış sayfa hazır.';
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = 'Kamera hatası: ${e.message ?? e.code}';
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
          selectedTool == 'PDF Oluştur' ||
          selectedTool == 'Belge Tara';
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

    if (selectedTool == 'Belge Tara') {
      if (scannedPaths.isEmpty && selectedUris.isEmpty) {
        setState(() => statusMessage =
            'Önce "Kamera ile Sayfa Çek" veya "Galeriden Görsel Seç" kullan.');
        return;
      }
    } else if (selectedTool == 'PDF Oluştur') {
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
        setState(
            () => statusMessage = 'Önbellek dosyası bulunamadı, tekrar seç.');
        return;
      }
    }

    setState(() => isBusy = true);
    _startProgressSimulation(selectedTool);

    try {
      if (selectedTool == 'Belge Tara') {
        final outPath = await _channel.invokeMethod<String>(
          'scanToPdf',
          {
            'paths': scannedPaths,
            'uris': selectedUris,
            'filter': scanFilter,
          },
        );
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        scannedPaths = [];
        statusMessage = 'Taranmış PDF hazır:\n$outPath';
      } else if (selectedTool == 'JPG -> PDF') {
        final outPath = await _channel.invokeMethod<String>(
          'imagesToPdf',
          {'uris': selectedUris},
        );
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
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
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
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
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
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
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'Ayrılmış PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF Sıkıştır') {
        final res = await _channel.invokeMapMethod<String, dynamic>(
          'compressPdf',
          {
            'cachedPath': cachedPath,
            'level': compressLevel,
          },
        );
        final outPath = res?['path'] as String?;
        final origBytes = (res?['origBytes'] as num?)?.toInt();
        final newBytes = (res?['newBytes'] as num?)?.toInt();
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage =
            'Sıkıştırıldı: ${_formatSize(origBytes)} -> ${_formatSize(newBytes)}';
      } else if (selectedTool == 'Sayfa Numaraları') {
        final outPath = await _channel.invokeMethod<String>(
          'addPageNumbers',
          {
            'cachedPath': cachedPath,
            'position': pageNumberPosition,
          },
        );
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'Numaralandırılmış PDF hazır:\n$outPath';
      } else if (selectedTool == 'Filigran') {
        final outPath = await _channel.invokeMethod<String>(
          'addWatermark',
          {
            'cachedPath': cachedPath,
            'text':
                watermarkText.trim().isEmpty ? 'TOSPİK' : watermarkText.trim(),
          },
        );
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'Filigranlı PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF İmzala') {
        final outPath = await _channel.invokeMethod<String>(
          'signPdf',
          {
            'cachedPath': cachedPath,
            'signaturePath': signaturePngPath,
          },
        );
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'İmzalı PDF hazır:\n$outPath';
      } else if (selectedTool == 'OCR PDF') {
        final res = await _channel.invokeMapMethod<String, dynamic>(
          'ocrPdfExtract',
          {
            'cachedPath': cachedPath,
            'sourceName': selectedName ?? 'belge.pdf',
          },
        );
        final txtPath = res?['txtPath'] as String?;
        final text = res?['text'] as String? ?? '';
        final list =
            txtPath == null || txtPath.isEmpty ? <String>[] : [txtPath];
        lastOcrText = text;
        _registerOutputs(list, selectedTool);
        statusMessage = 'OCR tamamlandı (${text.length} karakter).';
      } else if (selectedTool == 'PDF -> Word') {
        final outPath = await _channel.invokeMethod<String>(
          'pdfToDocx',
          {'cachedPath': cachedPath, 'sourceName': selectedName ?? 'belge.pdf'},
        );
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'DOCX hazır:\n$outPath';
      } else if (selectedTool == 'Word -> PDF') {
        final outPath = await _channel.invokeMethod<String>(
          'docxToPdf',
          {
            'cachedPath': cachedPath,
            'sourceName': selectedName ?? 'belge.docx',
          },
        );
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = 'PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF Döndür') {
        final outPath = await _channel.invokeMethod<String>(
          'rotatePdf',
          {'cachedPath': cachedPath, 'degrees': rotateDegrees},
        );
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        _registerOutputs(list, selectedTool);
        statusMessage = '$rotateDegrees° döndürülmüş PDF hazır:\n$outPath';
      } else if (selectedTool == 'TXT Dışa Aktar') {
        final outPath = await _channel.invokeMethod<String>(
          'exportPdfToTxt',
          {
            'cachedPath': cachedPath,
            'sourceName': selectedName ?? 'belge.pdf',
          },
        );
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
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
      setState(() {
        statusMessage = '$selectedTool hatası: ${e.message ?? e.code}';
      });
    } catch (e) {
      if (!mounted) return;
      _finishProgress(success: false);
      setState(() {
        statusMessage = 'Beklenmeyen hata: $e';
      });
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
          {
            'sourcePath': path,
            'mimeType': _mimeForPath(path),
          },
        );
      } else {
        await _channel.invokeMethod<void>(
          'shareFiles',
          {
            'sourcePaths': paths,
            'mimeType': _mimeForPaths(paths),
          },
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
        scannedPaths = [];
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
        statusMessage =
            'Önbellek yanıt vermedi (native clearCache eksik olabilir).';
      });
    }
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
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'İşleniyor...',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              processingStage,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedView() {
    final count = outputPaths.length;
    final firstName =
        count > 0 ? _fileNameFromPath(outputPaths.first) : 'dosya';
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _confettiController,
              builder: (context, _) {
                return CustomPaint(
                  painter: _ConfettiPainter(
                    progress: _confettiController.value,
                    particles: _particles,
                  ),
                );
              },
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
                    border:
                        Border.all(color: const Color(0xFF34C759), width: 7),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 64,
                    color: Color(0xFF34C759),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'İşlem tamamlandı',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  count > 1 ? '$count dosya hazır' : firstName,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  textAlign: TextAlign.center,
                ),
                if (selectedTool == 'PDF Sıkıştır') ...[
                  const SizedBox(height: 8),
                  Text(
                    statusMessage,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2E7D32),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (lastOcrText != null && lastOcrText!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 160),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        lastOcrText!,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: lastOcrText!));
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('OCR metni kopyalandı')),
                      );
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Metni kopyala'),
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
                    onPressed: () {
                      setState(() {
                        showCompleted = false;
                        currentTab = 1;
                      });
                    },
                    child: const Text(
                      'Dosyaya git',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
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
        selectedTool == 'PDF Oluştur' ||
        selectedTool == 'Belge Tara';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: 'Araç ara (ör. Tara, Sıkıştır, İmzala)...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
          ),
          onChanged: (v) => setState(() => searchQuery = v),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: categories.map((c) {
            final active = toolCategory == c;
            return ChoiceChip(
              label: Text(c),
              selected: active,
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
              onTap: () {
                setState(() {
                  selectedTool = tool.id;
                  selectedUris = [];
                  scannedPaths = [];
                  cachedPath = null;
                  outputPaths = [];
                  lastOcrText = null;
                  statusMessage = '${tool.label} seçildi.';
                });
              },
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? tool.color.withValues(alpha: 0.08)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? tool.color : Colors.grey.shade200,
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
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        if (selectedTool == 'Belge Tara') ...[
          const SizedBox(height: 14),
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: isBusy ? null : captureScanPage,
                    icon: const Icon(Icons.photo_camera),
                    label: Text(
                      scannedPaths.isEmpty
                          ? 'Kamera ile Sayfa Çek'
                          : 'Sayfa Ekle (${scannedPaths.length} çekildi)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('Filtre:',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      ChoiceChip(
                        label: const Text('Belge'),
                        selected: scanFilter == 'document',
                        onSelected: (_) =>
                            setState(() => scanFilter = 'document'),
                      ),
                      ChoiceChip(
                        label: const Text('Gri'),
                        selected: scanFilter == 'grayscale',
                        onSelected: (_) =>
                            setState(() => scanFilter = 'grayscale'),
                      ),
                      ChoiceChip(
                        label: const Text('Renkli'),
                        selected: scanFilter == 'color',
                        onSelected: (_) => setState(() => scanFilter = 'color'),
                      ),
                    ],
                  ),
                  if (scannedPaths.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => setState(() => scannedPaths = []),
                        child: const Text('Çekimleri sıfırla'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (selectedTool == 'PDF Sıkıştır') ...[
          const SizedBox(height: 14),
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Profil:',
                      style: TextStyle(fontWeight: FontWeight.w600)),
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
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    onPressed: isBusy ? null : openSignaturePad,
                    icon: const Icon(Icons.gesture),
                    label: Text(
                      signaturePngPath == null
                          ? 'İmza Çiz'
                          : 'İmzayı Yeniden Çiz (Hazır)',
                    ),
                  ),
                  if (signaturePngPath != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'İmza sağ alt köşeye eklenecek.',
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (selectedTool == 'PDF Oluştur') ...[
          const SizedBox(height: 14),
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    controller: _createTitleController,
                    decoration: const InputDecoration(
                      labelText: 'Belge başlığı',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) => createPdfTitle = v,
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _createBodyController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText:
                          'Metin (isteğe bağlı, görsellerle birlikte eklenir)',
                      border: OutlineInputBorder(),
                    ),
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
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _splitController,
                decoration: const InputDecoration(
                  labelText: 'Sayfa aralığı (ör. 1-2 veya 1,3,5)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => splitRange = v,
              ),
            ),
          ),
        ],
        if (selectedTool == 'Sayfa Numaraları') ...[
          const SizedBox(height: 14),
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Konum:',
                      style: TextStyle(fontWeight: FontWeight.w600)),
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
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _watermarkController,
                decoration: const InputDecoration(
                  labelText: 'Filigran metni',
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => watermarkText = v,
              ),
            ),
          ),
        ],
        if (selectedTool == 'PDF Döndür') ...[
          const SizedBox(height: 14),
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Açı:',
                      style: TextStyle(fontWeight: FontWeight.w600)),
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
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'JPEG Kalitesi: %$imageQuality',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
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
          label: Text(
            selectedTool == 'Belge Tara'
                ? 'Galeriden Görsel Seç'
                : selectedTool == 'PDF Oluştur'
                    ? 'Görsel Ekle (İsteğe Bağlı)'
                    : (multiPick ? 'Dosyaları Seç' : 'Dosya Seç'),
          ),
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
                onPressed: (!isBusy && hasOutput)
                    ? () => savePaths(outputPaths)
                    : null,
                icon: const Icon(Icons.download),
                label: Text(
                  outputPaths.length > 1
                      ? 'İndir (${outputPaths.length})'
                      : 'İndir',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: (!isBusy && hasOutput)
                    ? () => sharePaths(outputPaths)
                    : null,
                icon: const Icon(Icons.share),
                label: const Text('Paylaş'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(statusMessage, style: const TextStyle(fontSize: 14)),
                if (cachedPath != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Kaynak: $cachedPath',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ],
            ),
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Wrap(
            spacing: 8,
            children: filters.map((f) {
              final selected = filesFilter == f;
              return ChoiceChip(
                label: Text(f),
                selected: selected,
                onSelected: (_) => setState(() => filesFilter = f),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'Henüz dönüştürülmüş dosya yok.',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    final badgeColor = item.ext == 'DOCX'
                        ? const Color(0xFF1E88E5)
                        : item.ext == 'PDF'
                            ? const Color(0xFFE53935)
                            : item.ext == 'TXT'
                                ? const Color(0xFF00897B)
                                : const Color(0xFF43A047);

                    return Card(
                      elevation: 0,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: Colors.grey.shade200),
                      ),
                      child: ListTile(
                        onTap: () => openItem(item),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            item.ext,
                            style: TextStyle(
                              color: badgeColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        title: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF3CD),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  item.tool,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF795548),
                                  ),
                                ),
                              ),
                              Text(
                                _formatDate(item.createdAt),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'open') {
                              openItem(item);
                            } else if (value == 'save') {
                              savePaths([item.path]);
                            } else if (value == 'share') {
                              sharePaths([item.path]);
                            } else if (value == 'remove') {
                              setState(() {
                                processedItems.removeAt(
                                    processedItems.indexOf(item));
                              });
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'open', child: Text('Aç')),
                            PopupMenuItem(value: 'save', child: Text('İndir')),
                            PopupMenuItem(value: 'share', child: Text('Paylaş')),
                            PopupMenuItem(
                              value: 'remove',
                              child: Text('Listeden kaldır'),
                            ),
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
      body = currentTab == 0 ? _buildToolsTab() : _buildFilesTab();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          currentTab == 1 && !showProcessing && !showCompleted
              ? 'Dosyalar'
              : 'Tospik PDF Dönüştürücü',
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Önbelleği Temizle',
            onPressed: isBusy ? null : clearCache,
            icon: const Icon(Icons.cleaning_services_outlined),
          ),
        ],
      ),
      body: body,
      bottomNavigationBar: (showProcessing || showCompleted)
          ? null
          : NavigationBar(
              selectedIndex: currentTab,
              onDestinationSelected: (i) => setState(() => currentTab = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.build_outlined),
                  selectedIcon: Icon(Icons.build),
                  label: 'Araçlar',
                ),
                NavigationDestination(
                  icon: Icon(Icons.folder_outlined),
                  selectedIcon: Icon(Icons.folder),
                  label: 'Dosyalar',
                ),
              ],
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
            onPanUpdate: (d) =>
                setState(() => _strokes.last.add(d.localPosition)),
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
        FilledButton(
          onPressed: _exportPng,
          child: const Text('Kaydet'),
        ),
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

  const _ConfettiPainter({
    required this.progress,
    required this.particles,
  });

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
          Rect.fromCenter(
              center: Offset.zero, width: p.size, height: p.size * 0.6),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
