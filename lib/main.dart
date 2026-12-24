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
      title: 'Tospik PDF Dönüştürücü',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String mode = 'PDF -> Word (DOCX)';
  String? selectedFileName;
  String statusText = 'Henüz dosya seçilmedi.';

  Future<void> pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'docx'],
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        selectedFileName = result.files.single.name;
        statusText = 'Hazır: $selectedFileName ($mode)';
      });
    }
  }

  void runConvertStub() {
    if (selectedFileName == null) {
      setState(() => statusText = 'Önce bir PDF veya DOCX dosyası seç.');
      return;
    }
    setState(() {
      statusText =
          'Adım 1 tamam: "$selectedFileName" için "$mode" motoru bir sonraki adımda bağlanacak.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tospik PDF Dönüştürücü')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'PDF -> Word (DOCX)', label: Text('PDF → Word')),
                ButtonSegment(value: 'Word -> PDF', label: Text('Word → PDF')),
              ],
              selected: {mode},
              onSelectionChanged: (val) => setState(() => mode = val.first),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: pickFile,
              icon: const Icon(Icons.upload_file),
              label: const Text('Dosya Seç (PDF / DOCX)'),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: runConvertStub,
              icon: const Icon(Icons.sync),
              label: const Text('Dönüştür (Adım 1 İskelet)'),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(statusText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
