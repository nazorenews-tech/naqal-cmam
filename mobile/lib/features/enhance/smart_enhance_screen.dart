import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/services/aura_api_client.dart';
import '../../core/services/photo_repository.dart';
import '../../models/photo_item.dart';
import '../../widgets/before_after_slider.dart';
import '../editor/ai_editor_screen.dart';

class SmartEnhanceScreen extends StatefulWidget {
  final PhotoItem photo;
  const SmartEnhanceScreen({super.key, required this.photo});

  @override
  State<SmartEnhanceScreen> createState() => _SmartEnhanceScreenState();
}

class _SmartEnhanceScreenState extends State<SmartEnhanceScreen> {
  final _api = AuraApiClient();
  String? _enhancedPath;
  String? _statusMessage;
  bool _compareMode = true;
  bool _loading = false;

  Future<void> _runSmartEnhance() async {
    setState(() {
      _loading = true;
      _statusMessage = null;
    });
    try {
      final res = await _api.smartEnhance(File(widget.photo.originalPath));
      final bytes = base64Decode(res['image_base64'] as String);
      if (!mounted) return;
      final version = await context.read<PhotoRepository>().saveDerivedBytes(
            parent: widget.photo,
            bytes: bytes,
            label: 'Smart Enhance',
            engine: res['engine'] as String? ?? 'local_computational',
          );
      setState(() {
        _enhancedPath = version.path;
        _statusMessage = res['summary_ar'] as String?;
      });
    } catch (e) {
      setState(() => _statusMessage = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final activeAfter = _enhancedPath ?? widget.photo.latestPath;

    return Scaffold(
      appBar: AppBar(title: Text(l.smartEnhance)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: (_compareMode && activeAfter != widget.photo.originalPath)
                  ? BeforeAfterSlider(
                      beforePath: widget.photo.originalPath,
                      afterPath: activeAfter,
                      beforeLabel: 'Original',
                      afterLabel: 'Enhanced',
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.file(
                        File(activeAfter),
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
                    ),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 12),
              Text(_statusMessage!, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _runSmartEnhance,
                    icon: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_fix_high),
                    label: Text(l.smartEnhance),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () => setState(() => _compareMode = !_compareMode),
                  child: Text(l.compareOriginal),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.chat_bubble_outline),
                label: Text(l.aiEditor),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AiEditorScreen(photo: widget.photo),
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
