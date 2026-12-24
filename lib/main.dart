import 'package:flutter/material.dart';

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
  String statusMessage = 'Bir araç seç ve dönüştürme akışını test et.';

  final List<String> tools = [
    'PDF → Word',
    'Word → PDF',
    'PDF → JPG',
    'JPG → PDF',
    'PDF Birleştir',
  ];

  void pickFilesPlaceholder() {
    setState(() {
      statusMessage =
          '$selectedTool için dosya seçici (file_picker SDK çakışması çözülünce) bağlanacak.';
    });
  }

  void startConversionStub() {
    setState(() {
      statusMessage = 'Hazır: "$selectedTool" akışı test edildi.';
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
              onPressed: pickFilesPlaceholder,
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
