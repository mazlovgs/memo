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
  String? selectedUri;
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

  Future<void> pickFileNative() async {
    try {
      final result = await _channel.invokeMethod<String>(
        'pickFile',
        {'mimeType': _mimeForTool(selectedTool)},
      );
      if (!mounted) return;
      if (result == null || result.isEmpty) {
        setState(() => statusMessage = 'Dosya seçimi iptal edildi.');
        return;
      }
      setState(() {
        selectedUri = result;
        statusMessage = 'Seçildi: $result';
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        statusMessage = 'Dosya seçici hatası: ${e.message ?? e.code}';
      });
    }
  }

  void startFlow() {
    if (selectedUri == null) {
      setState(() => statusMessage = 'Önce "Dosya Seç" ile bir dosya seç.');
      return;
    }
    setState(() {
      statusMessage = '$selectedTool hazır -> $selectedUri';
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
              onPressed: pickFileNative,
              icon: const Icon(Icons.folder_open),
              label: const Text('Dosya Seç'),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: startFlow,
              icon: const Icon(Icons.auto_fix_high),
              label: Text('Başlat: $selectedTool'),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  statusMessage,
                  style: const TextStyle(fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
