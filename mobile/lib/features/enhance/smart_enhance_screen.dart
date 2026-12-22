import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/services/aura_api_client.dart';
import '../../core/services/on_device_processor.dart';
import '../../core/services/photo_repository.dart';
import '../../core/theme/aura_theme.dart';
import '../../models/photo_item.dart';
import '../../widgets/before_after_slider.dart';
import '../../widgets/filter_presets.dart';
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
  bool _showManual = false;

  // Manual studio controls
  double _brightness = 1.0;
  double _contrast = 1.0;
  double _saturation = 1.0;
  double _warmth = 0.0;
  double _vignette = 0.0;
  int _quarterTurns = 0;
  int _filterIdx = 0;

  Future<void> _runMode(EnhanceMode mode, String labelAr) async {
    setState(() {
      _loading = true;
      _statusMessage = null;
    });
    try {
      final originalFile = File(widget.photo.originalPath);
      late final dynamic bytes;
      String engine;
      String summary;

      if (mode == EnhanceMode.smart) {
        try {
          final res = await _api.smartEnhance(originalFile);
          bytes = base64Decode(res['image_base64'] as String);
          engine = res['engine'] as String? ?? 'backend_enhance';
          summary =
              res['summary_ar'] as String? ?? 'تم تحسين الصورة عبر الخادم.';
        } catch (_) {
          final raw = await originalFile.readAsBytes();
          bytes = await OnDeviceProcessor.enhanceByMode(
            rawBytes: raw,
            mode: mode,
          );
          engine = 'on_device_computational';
          summary =
              'تم تحسين الإضاءة والظلال والتباين محلياً على جهازك (بدون إنترنت).';
        }
      } else {
        final raw = await originalFile.readAsBytes();
        bytes = await OnDeviceProcessor.enhanceByMode(
          rawBytes: raw,
          mode: mode,
        );
        engine = 'on_device_computational';
        summary = 'تم تطبيق معالجة $labelAr مع حفظ الصورة الأصلية كما هي.';
      }

      if (!mounted) return;
      final version = await context.read<PhotoRepository>().saveDerivedBytes(
            parent: widget.photo,
            bytes: bytes,
            label: labelAr,
            engine: engine,
          );
      setState(() {
        _enhancedPath = version.path;
        _statusMessage = summary;
        _compareMode = true;
      });
    } catch (e) {
      setState(() => _statusMessage = 'تعذر تحسين الصورة: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _applyManualEdits() async {
    setState(() {
      _loading = true;
      _statusMessage = null;
    });
    try {
      final raw = await File(widget.photo.originalPath).readAsBytes();
      final matrix = _filterIdx > 0
          ? auraFilterPresets[_filterIdx].blendedMatrix(0.9)
          : null;
      final bytes = await OnDeviceProcessor.applyManual(
        ManualAdjustParams(
          rawBytes: raw,
          brightness: _brightness,
          contrast: _contrast,
          saturation: _saturation,
          warmth: _warmth,
          vignette: _vignette,
          rotateQuarterTurns: _quarterTurns,
          filterMatrix: matrix,
        ),
      );
      if (!mounted) return;
      final version = await context.read<PhotoRepository>().saveDerivedBytes(
            parent: widget.photo,
            bytes: bytes,
            label: 'Manual Edit',
            engine: 'on_device_studio',
          );
      setState(() {
        _enhancedPath = version.path;
        _statusMessage = 'تم حفظ التعديلات اليدوية كنسخة جديدة.';
        _compareMode = true;
      });
    } catch (e) {
      setState(() => _statusMessage = 'تعذر تطبيق التعديلات: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final activeAfter = _enhancedPath ?? widget.photo.latestPath;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.smartEnhance),
        actions: [
          IconButton(
            tooltip: 'Manual Studio',
            icon: Icon(
              _showManual ? Icons.tune : Icons.tune_outlined,
              color: _showManual ? AuraTheme.skyAccent : Colors.white,
            ),
            onPressed: () => setState(() => _showManual = !_showManual),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(14),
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
              const SizedBox(height: 8),
              Text(
                _statusMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AuraTheme.skyLight),
              ),
            ],
            const SizedBox(height: 10),
            // One-tap computational enhancement modes
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _modeChip('ذكي', EnhanceMode.smart, Icons.auto_fix_high),
                  _modeChip('ليلي', EnhanceMode.night, Icons.nights_stay),
                  _modeChip('HDR', EnhanceMode.hdr, Icons.hdr_on),
                  _modeChip('سينمائي', EnhanceMode.cinematic, Icons.movie_filter),
                  _modeChip('بورتريه', EnhanceMode.portrait, Icons.portrait),
                ],
              ),
            ),
            if (_showManual) ...[
              const SizedBox(height: 8),
              Container(
                constraints: const BoxConstraints(maxHeight: 205),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AuraTheme.bgSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AuraTheme.glassBorder),
                ),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    _sliderRow('الإضاءة', _brightness, 0.6, 1.5,
                        (v) => setState(() => _brightness = v)),
                    _sliderRow('التباين', _contrast, 0.6, 1.5,
                        (v) => setState(() => _contrast = v)),
                    _sliderRow('التشبع', _saturation, 0.0, 1.8,
                        (v) => setState(() => _saturation = v)),
                    _sliderRow('الحرارة', _warmth, -1.0, 1.0,
                        (v) => setState(() => _warmth = v)),
                    _sliderRow('تعتيم الأطراف', _vignette, 0.0, 1.0,
                        (v) => setState(() => _vignette = v)),
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: auraFilterPresets.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (_, i) => ChoiceChip(
                          label: Text(auraFilterPresets[i].labelAr,
                              style: const TextStyle(fontSize: 11)),
                          selected: _filterIdx == i,
                          onSelected: (_) => setState(() => _filterIdx = i),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () =>
                              setState(() => _quarterTurns = (_quarterTurns + 1) % 4),
                          icon: const Icon(Icons.rotate_right, size: 18),
                          label: const Text('تدوير 90°'),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _loading ? null : _applyManualEdits,
                            child: const Text('تطبيق وحفظ نسخة'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed:
                        _loading ? null : () => _runMode(EnhanceMode.smart, 'تحسين ذكي'),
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
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => setState(() => _compareMode = !_compareMode),
                  child: Text(l.compareOriginal),
                ),
              ],
            ),
            const SizedBox(height: 8),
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

  Widget _modeChip(String label, EnhanceMode mode, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        avatar: Icon(icon, size: 16, color: AuraTheme.skyAccent),
        label: Text(label),
        onPressed: _loading ? null : () => _runMode(mode, label),
      ),
    );
  }

  Widget _sliderRow(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Row(
      children: [
        SizedBox(width: 82, child: Text(label, style: const TextStyle(fontSize: 12))),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
