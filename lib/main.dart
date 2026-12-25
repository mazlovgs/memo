import 'dart:async';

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
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const ConverterHomePage(),
    );
  }
}

class ConverterHomePage extends StatefulWidget {
  const ConverterHomePage({super.key});

  @override
  State<ConverterHomePage> createState() => _ConverterHomePageState();
}

class _ConverterHomePageState extends State<ConverterHomePage> {
  static const MethodChannel _channel = MethodChannel('tospik/saf_picker');

  String selectedTool = 'PDF -> Word';
  List<String> selectedUris = [];
  String? selectedName;
  int? selectedSize;
  String? cachedPath;
  List<String> outputPaths = [];
  bool isBusy = false;
  String statusMessage = 'Bir araç seç ve dönüştürme akışını test et.';

  final List<String> tools = [
    'PDF -> Word',
    'Word -> PDF',
    'PDF -> JPG',
    'JPG -> PDF',
    'PDF Birleştir',
  ];

  String _mimeForTool(String tool) {
    if (tool == 'Word -> PDF') {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    if (tool == 'JPG -> PDF') {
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

  Future<void> pickFileNative() async {
    if (isBusy) return;
    setState(() => isBusy = true);
    try {
      final allowMultiple = selectedTool == 'PDF Birleştir';
      final uris = await _channel.invokeListMethod<String>(
        'pickFiles',
        {
          'mimeType': _mimeForTool(selectedTool),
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
            ? '${list.length} PDF seçildi (ilki: $name).'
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
    if (selectedUris.isEmpty) {
      setState(() => statusMessage = 'Önce "Dosya Seç" ile bir dosya seç.');
      return;
    }

    if (selectedTool == 'JPG -> PDF') {
      setState(() {
        isBusy = true;
        statusMessage = 'PDF oluşturuluyor...';
      });
      try {
        final outPath = await _channel.invokeMethod<String>(
          'imagesToPdf',
          {'uris': [selectedUris.first]},
        );
        if (!mounted) return;
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        setState(() {
          outputPaths = list;
          isBusy = false;
          statusMessage = 'PDF oluşturuldu:\n$outPath';
        });
      } on PlatformException catch (e) {
        if (!mounted) return;
        setState(() {
          isBusy = false;
          statusMessage = 'PDF hatası: ${e.message ?? e.code}';
        });
      }
      return;
    }

    if (selectedTool == 'PDF -> JPG') {
      if (cachedPath == null) {
        setState(
            () => statusMessage = 'Önbellek dosyası bulunamadı, tekrar seç.');
        return;
      }
      setState(() {
        isBusy = true;
        statusMessage = 'PDF sayfalara ayrılıyor...';
      });
      try {
        final paths = await _channel.invokeListMethod<String>(
          'pdfToJpg',
          {'cachedPath': cachedPath},
        );
        if (!mounted) return;
        final list = paths ?? const <String>[];
        setState(() {
          outputPaths = list;
          isBusy = false;
          statusMessage =
              '${list.length} sayfa JPG üretildi:\n${list.join('\n')}';
        });
      } on PlatformException catch (e) {
        if (!mounted) return;
        setState(() {
          isBusy = false;
          statusMessage = 'PDF -> JPG hatası: ${e.message ?? e.code}';
        });
      }
      return;
    }

    if (selectedTool == 'PDF Birleştir') {
      if (selectedUris.length < 2) {
        setState(() => statusMessage = 'Birleştirmek için en az 2 PDF seç.');
        return;
      }
      setState(() {
        isBusy = true;
        statusMessage = '${selectedUris.length} PDF birleştiriliyor...';
      });
      try {
        final outPath = await _channel.invokeMethod<String>(
          'mergePdfs',
          {'uris': selectedUris},
        );
        if (!mounted) return;
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        setState(() {
          outputPaths = list;
          isBusy = false;
          statusMessage = 'Birleşik PDF hazır:\n$outPath';
        });
      } on PlatformException catch (e) {
        if (!mounted) return;
        setState(() {
          isBusy = false;
          statusMessage = 'Birleştirme hatası: ${e.message ?? e.code}';
        });
      }
      return;
    }

    if (selectedTool == 'PDF -> Word') {
      if (cachedPath == null) {
        setState(
            () => statusMessage = 'Önbellek dosyası bulunamadı, tekrar seç.');
        return;
      }
      setState(() {
        isBusy = true;
        statusMessage = 'PDF metni OCR ile okunup DOCX hazırlanıyor...';
      });
      try {
        final outPath = await _channel.invokeMethod<String>(
          'pdfToDocx',
          {'cachedPath': cachedPath, 'sourceName': selectedName ?? 'belge.pdf'},
        );
        if (!mounted) return;
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        setState(() {
          outputPaths = list;
          isBusy = false;
          statusMessage = 'DOCX hazır:\n$outPath';
        });
      } on PlatformException catch (e) {
        if (!mounted) return;
        setState(() {
          isBusy = false;
          statusMessage =
              'PDF -> Word hatası: ${e.message ?? e.code}\n(Native tarafta pdfToDocx eklenmemiş olabilir.)';
        });
      }
      return;
    }

    if (selectedTool == 'Word -> PDF') {
      if (cachedPath == null) {
        setState(
            () => statusMessage = 'Önbellek dosyası bulunamadı, tekrar seç.');
        return;
      }
      setState(() {
        isBusy = true;
        statusMessage = 'DOCX paragrafları PDF\'e aktarılıyor...';
      });
      try {
        final outPath = await _channel.invokeMethod<String>(
          'docxToPdf',
          {'cachedPath': cachedPath, 'sourceName': selectedName ?? 'belge.docx'},
        );
        if (!mounted) return;
        final list =
            outPath == null || outPath.isEmpty ? <String>[] : [outPath];
        setState(() {
          outputPaths = list;
          isBusy = false;
          statusMessage = 'PDF hazır:\n$outPath';
        });
      } on PlatformException catch (e) {
        if (!mounted) return;
        setState(() {
          isBusy = false;
          statusMessage =
              'Word -> PDF hatası: ${e.message ?? e.code}\n(Native tarafta docxToPdf eklenmemiş olabilir.)';
        });
      }
      return;
    }
  }

  Future<void> saveOutput() async {
    if (isBusy || outputPaths.isEmpty) return;
    setState(() => isBusy = true);
    try {
      var savedCount = 0;
      for (final path in outputPaths) {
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

  Future<void> shareOutput() async {
    if (isBusy || outputPaths.isEmpty) return;
    setState(() => isBusy = true);
    try {
      if (outputPaths.length == 1) {
        final path = outputPaths.first;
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
            'sourcePaths': outputPaths,
            'mimeType': _mimeForPaths(outputPaths),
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
        selectedName = null;
        selectedSize = null;
        cachedPath = null;
        outputPaths = [];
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

  @override
  Widget build(BuildContext context) {
    final hasOutput = outputPaths.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tospik PDF Dönüştürücü'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Önbelleği Temizle',
            onPressed: isBusy ? null : clearCache,
            icon: const Icon(Icons.cleaning_services_outlined),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Ne yapmak istiyorsun?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: tools.map((tool) {
                final isSelected = tool == selectedTool;
                return ChoiceChip(
                  label: Text(tool),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      selectedTool = tool;
                      selectedUris = [];
                      outputPaths = [];
                      statusMessage = '$tool seçildi.';
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: isBusy ? null : pickFileNative,
              icon: const Icon(Icons.folder_open),
              label: Text(
                selectedTool == 'PDF Birleştir'
                    ? 'PDF Dosyaları Seç'
                    : 'Dosya Seç',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: isBusy ? null : startFlow,
              icon: const Icon(Icons.auto_fix_high),
              label: Text('Başlat: $selectedTool'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: (!isBusy && hasOutput) ? saveOutput : null,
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
                    onPressed: (!isBusy && hasOutput) ? shareOutput : null,
                    icon: const Icon(Icons.share),
                    label: const Text('Paylaş'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: SingleChildScrollView(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          statusMessage,
                          style: const TextStyle(fontSize: 15),
                        ),
                        if (cachedPath != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Kaynak: $cachedPath',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
