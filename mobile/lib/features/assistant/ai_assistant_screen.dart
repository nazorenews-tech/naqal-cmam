import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/services/aura_api_client.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _api = AuraApiClient();
  final _picker = ImagePicker();
  final _qCtrl = TextEditingController();
  File? _image;
  String? _reply;
  bool _loading = false;

  Future<void> _pick() async {
    final x = await _picker.pickImage(source: ImageSource.gallery);
    if (x != null) setState(() => _image = File(x.path));
  }

  Future<void> _ask() async {
    if (_image == null || _qCtrl.text.trim().isEmpty) return;
    setState(() => _loading = true);
    try {
      final res = await _api.askAssistant(
        imageFile: _image!,
        question: _qCtrl.text.trim(),
        deviceCapabilities: const {},
        language: Localizations.localeOf(context).languageCode,
      );
      setState(() => _reply = res['advice'] as String?);
    } catch (e) {
      setState(() => _reply = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Photo Assistant')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ElevatedButton.icon(
            onPressed: _pick,
            icon: const Icon(Icons.photo),
            label: const Text('اختر صورة للتحليل'),
          ),
          if (_image != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.file(_image!, height: 200, fit: BoxFit.cover),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _qCtrl,
            decoration: InputDecoration(
              labelText: 'اسأل: كيف أصور هذا المشهد بشكل أفضل؟',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _loading ? null : _ask,
            child: const Text('احصل على نصيحة تصوير'),
          ),
          if (_loading) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
          if (_reply != null) ...[
            const SizedBox(height: 16),
            Text(_reply!, style: const TextStyle(height: 1.5)),
          ],
        ],
      ),
    );
  }
}
