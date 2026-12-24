import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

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
  String selectedTool = 'PDF → Word';
  String? selectedFileName;
  String? selectedFilePath;
  String statusMessage = 'Bir araç seç, sonra telefonundan dosya seç.';

  final List<String> tools = [
    'PDF → Word',
    'Word → PDF',
    'PDF → JPG',
    'JPG → PDF',
    'PDF Birleştir',
  ];

  Future<void> pickFiles() async {
    final allowMultiple = selectedTool == 'PDF Birleştir' || selectedTool == 'JPG → PDF';
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: allowMultiple,
      type: FileType.any,
    );

    if (result == null || result.files.isEmpty) {
      setState(() => statusMessage = 'Dosya seçimi iptal edildi.');
      return;
    }

    final names = result.files.map((f) => f.name).join(', ');
    setState(() {
      selectedFileName = names;
      selectedFilePath = result.files.first.path;
      statusMessage = 'Seçildi: $names\nŞimdi "$selectedTool" işlemini başlatabilirsin.';
    });
  }

  void startConversionStub() {
    if (selectedFileName == null) {
      setState(() => statusMessage = 'Önce "Dosya Seç" butonuna bas.');
      return;
    }
    setState(() {
      statusMessage =
          'Hazır: $selectedFileName için "$selectedTool" dönüşüm motoru bir sonraki adımda bağlanacak.';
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
                      statusMessage = '$tool seçildi. Şimdi dosya seç.';
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: pickFiles,
              icon: const Icon(Icons.folder_open),
              label: const Text('Dosya Seç'),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: startConversionStub,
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
