import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../core/services/aura_api_client.dart';

class DocumentScannerScreen extends StatefulWidget {
  const DocumentScannerScreen({super.key});

  @override
  State<DocumentScannerScreen> createState() => _DocumentScannerScreenState();
}

class _DocumentScannerScreenState extends State<DocumentScannerScreen> {
  final _picker = ImagePicker();
  final _api = AuraApiClient();
  final List<File> _pages = [];
  String _ocrText = '';
  bool _busy = false;

  Future<void> _addPage(ImageSource source) async {
    final x = await _picker.pickImage(source: source, imageQuality: 95);
    if (x != null) setState(() => _pages.add(File(x.path)));
  }

  Future<void> _exportPdf() async {
    if (_pages.isEmpty) return;
    final doc = pw.Document();
    for (final page in _pages) {
      final bytes = await page.readAsBytes();
      final image = pw.MemoryImage(bytes);
      doc.addPage(pw.Page(build: (_) => pw.Center(child: pw.Image(image))));
    }
    await Printing.sharePdf(
      bytes: await doc.save(),
      filename: 'aura_scan_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
  }

  Future<void> _runOcr() async {
    if (_pages.isEmpty) return;
    setState(() => _busy = true);
    try {
      final res = await _api.runAiTool(
        endpoint: 'ocr',
        imageFile: _pages.last,
        fields: const {},
      );
      setState(() => _ocrText = res['extracted_text'] as String? ?? '');
    } catch (e) {
      setState(() => _ocrText = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Document Scanner')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _addPage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('تصوير صفحة'),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: () => _addPage(ImageSource.gallery),
                  icon: const Icon(Icons.add_photo_alternate),
                  label: const Text('من المعرض'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('عدد الصفحات: ${_pages.length}'),
            const SizedBox(height: 12),
            if (_pages.isNotEmpty)
              SizedBox(
                height: 140,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _pages.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(_pages[i], width: 110, fit: BoxFit.cover),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _pages.isEmpty ? null : _exportPdf,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('تصدير PDF'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: (_pages.isEmpty || _busy) ? null : _runOcr,
                    icon: const Icon(Icons.text_snippet_outlined),
                    label: const Text('استخراج النص OCR'),
                  ),
                ),
              ],
            ),
            if (_ocrText.isNotEmpty) ...[
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: SelectableText(_ocrText),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
