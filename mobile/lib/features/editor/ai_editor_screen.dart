import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/services/aura_api_client.dart';
import '../../core/services/photo_repository.dart';
import '../../models/editor_message.dart';
import '../../models/photo_item.dart';
import '../../widgets/before_after_slider.dart';

class AiEditorScreen extends StatefulWidget {
  final PhotoItem photo;
  const AiEditorScreen({super.key, required this.photo});

  @override
  State<AiEditorScreen> createState() => _AiEditorScreenState();
}

class _AiEditorScreenState extends State<AiEditorScreen> {
  final _api = AuraApiClient();
  final _controller = TextEditingController();
  final List<EditorMessage> _messages = [];
  final List<String> _historyInstructions = [];
  late String _workingPath;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _workingPath = widget.photo.latestPath;
  }

  Future<void> _sendInstruction() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    _controller.clear();
    setState(() {
      _sending = true;
      _messages.add(EditorMessage(
        isUser: true,
        text: text,
        timestamp: DateTime.now(),
      ));
    });

    try {
      final res = await _api.conversationalEdit(
        imageFile: File(_workingPath),
        instruction: text,
        history: _historyInstructions,
      );
      final outBytes = base64Decode(res['image_base64'] as String);
      if (!mounted) return;
      final version = await context.read<PhotoRepository>().saveDerivedBytes(
            parent: widget.photo,
            bytes: outBytes,
            label: text,
            engine: res['engine'] as String? ?? 'cloud',
            ext: 'png',
          );
      setState(() {
        _workingPath = version.path;
        _historyInstructions.add(text);
        _messages.add(EditorMessage(
          isUser: false,
          text: res['assistant_reply'] as String? ?? 'تم تطبيق التعديل.',
          resultImagePath: version.path,
          engine: res['engine'] as String?,
          timestamp: DateTime.now(),
        ));
      });
    } catch (e) {
      setState(() {
        _messages.add(EditorMessage(
          isUser: false,
          text: 'تعذر تنفيذ التعديل: $e',
          timestamp: DateTime.now(),
        ));
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.aiEditor)),
      body: Column(
        children: [
          SizedBox(
            height: 280,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: BeforeAfterSlider(
                beforePath: widget.photo.originalPath,
                afterPath: _workingPath,
                beforeLabel: 'Original',
                afterLabel: 'AI Edit',
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                if (_messages.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      l.aiEditorPrompt,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ..._messages.map(
                  (m) => Align(
                    alignment:
                        m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: m.isUser
                            ? const Color(0xFF0284C7)
                            : const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(m.text),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: l.aiEditorPrompt,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onSubmitted: (_) => _sendInstruction(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _sendInstruction,
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
