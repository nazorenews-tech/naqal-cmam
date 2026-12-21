import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/services/aura_api_client.dart';
import '../../widgets/glass_card.dart';

class AiStudioScreen extends StatefulWidget {
  const AiStudioScreen({super.key});

  @override
  State<AiStudioScreen> createState() => _AiStudioScreenState();
}

class _AiStudioScreenState extends State<AiStudioScreen> {
  final _api = AuraApiClient();
  final _picker = ImagePicker();
  final _promptCtrl = TextEditingController();
  File? _selected;
  String? _status;
  bool _loading = false;
  String? _resultB64;

  Future<void> _pickImage() async {
    final x = await _picker.pickImage(source: ImageSource.gallery);
    if (x != null) setState(() => _selected = File(x.path));
  }

  Future<void> _runTool(String endpoint, String fieldKey) async {
    if (_selected == null) {
      setState(() => _status = 'اختر صورة أولاً.');
      return;
    }
    setState(() {
      _loading = true;
      _status = null;
      _resultB64 = null;
    });
    try {
      final res = await _api.runAiTool(
        endpoint: endpoint,
        imageFile: _selected!,
        fields: {fieldKey: _promptCtrl.text.trim()},
      );
      setState(() {
        _resultB64 = res['image_base64'] as String?;
        _status = res['summary'] as String?;
      });
    } catch (e) {
      setState(() => _status = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Studio')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GlassCard(
            onTap: _pickImage,
            child: _selected == null
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(child: Text('اضغط لاختيار صورة من المعرض')),
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(_selected!, height: 220, fit: BoxFit.cover),
                  ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _promptCtrl,
            decoration: InputDecoration(
              labelText: 'وصف العنصر المراد إزالته أو الخلفية المطلوبة',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton(
                onPressed: _loading
                    ? null
                    : () => _runTool('remove-object', 'description'),
                child: const Text('إزالة عنصر'),
              ),
              ElevatedButton(
                onPressed: _loading
                    ? null
                    : () => _runTool('background', 'background_prompt'),
                child: const Text('تغيير الخلفية'),
              ),
              ElevatedButton(
                onPressed:
                    _loading ? null : () => _runTool('upscale', 'style'),
                child: const Text('تحسين الدقة Upscale'),
              ),
              ElevatedButton(
                onPressed:
                    _loading ? null : () => _runTool('portrait', 'preset'),
                child: const Text('Portrait AI'),
              ),
            ],
          ),
          if (_loading) ...[
            const SizedBox(height: 20),
            const Center(child: CircularProgressIndicator()),
          ],
          if (_status != null) ...[
            const SizedBox(height: 16),
            Text(_status!, textAlign: TextAlign.center),
          ],
          if (_resultB64 != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(base64Decode(_resultB64!)),
            ),
          ],
        ],
      ),
    );
  }
}
