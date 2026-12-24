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

  String selectedTool = 'PDF -> JPG';
  String? selectedUri;
  String? selectedName;
  int? selectedSize;
  String? cachedPath;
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
    if (tool.startsWith('Word')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    if (tool.startsWith('JPG')) {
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

  Future<void> pickFileNative() async {
    if (isBusy) return;
    setState(() => isBusy = true);
    try {
      final uri = await _channel.invokeMethod<String>(
        'pickFile',
        {'mimeType': _mimeForTool(selectedTool)},
      );
      if (!mounted) return;
      if (uri == null || uri.isEmpty) {
        setState(() {
          isBusy = false;
          statusMessage = 'Dosya seçimi iptal edildi.';
        });
        return;
      }

      final meta = await _channel.invokeMapMethod<String, dynamic>(
        'getFileMeta',
        {'uri': uri},
      );
      if (!mounted) return;

      final name = meta?['name'] as String? ?? 'dosya';
      final size = (meta?['size'] as num?)?.toInt();
      final cache = meta?['cachedPath'] as String?;

      setState(() {
        selectedUri = uri;
        selectedName = name;
        selectedSize = size;
        cachedPath = cache;
        isBusy = false;
        statusMessage =
            'Seçildi: $name (${_formatSize(size)})\nÖnbellek hazır.';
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
    if (selectedUri == null) {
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
          {
            'uris': [selectedUri!],
          },
        );
        if (!mounted) return;
        setState(() {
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
        setState(() => statusMessage = 'Önbellek dosyası bulunamadı, tekrar seç.');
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

    setState(() {
      statusMessage =
          '$selectedTool için dosya hazır: ${selectedName ?? selectedUri}\n(Bu dönüşüm motoru sıradaki adımda eklenecek.)';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tospik PDF Dönüştürücü'),
        centerTitle: true,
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
              label: const Text('Dosya Seç'),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: isBusy ? null : startFlow,
              icon: const Icon(Icons.auto_fix_high),
              label: Text('Başlat: $selectedTool'),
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
