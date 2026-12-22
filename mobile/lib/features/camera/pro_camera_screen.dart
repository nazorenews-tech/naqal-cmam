import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/services/device_capabilities.dart';
import '../../core/services/on_device_processor.dart';
import '../../core/services/photo_repository.dart';
import '../../core/theme/aura_theme.dart';
import '../../widgets/filter_presets.dart';
import '../enhance/smart_enhance_screen.dart';

enum CameraMode {
  photo,
  pro,
  video,
  night,
  hdr,
  cinematic,
  portrait,
  burst,
}

extension _CameraModeExt on CameraMode {
  String get labelAr {
    switch (this) {
      case CameraMode.photo:
        return 'صورة';
      case CameraMode.pro:
        return 'احترافي';
      case CameraMode.video:
        return 'فيديو';
      case CameraMode.night:
        return 'ليلي';
      case CameraMode.hdr:
        return 'HDR';
      case CameraMode.cinematic:
        return 'سينمائي';
      case CameraMode.portrait:
        return 'بورتريه';
      case CameraMode.burst:
        return 'متتابع';
    }
  }

  String get hintAr {
    switch (this) {
      case CameraMode.photo:
        return 'وضع تلقائي ذكي • اضغط على أي مكان للتركيز';
      case CameraMode.pro:
        return 'تحكم يدوي بالتعريض والزوم وقفل التركيز';
      case CameraMode.video:
        return 'تسجيل فيديو حقيقي بالدقة المختارة';
      case CameraMode.night:
        return 'وضع ليلي: ثبّت يدك لرفع الظلال وتقليل التشويش';
      case CameraMode.hdr:
        return 'HDR حسابي: يوازن الإضاءة العالية والظلال تلقائياً';
      case CameraMode.cinematic:
        return 'وضع سينمائي بألوان درامية وعمق بصري';
      case CameraMode.portrait:
        return 'بورتريه يحافظ على الملامح مع إضاءة ناعمة';
      case CameraMode.burst:
        return 'يلتقط 3 لقطات سريعة متتالية للحركة';
    }
  }

  EnhanceMode? get enhanceMode {
    switch (this) {
      case CameraMode.night:
        return EnhanceMode.night;
      case CameraMode.hdr:
        return EnhanceMode.hdr;
      case CameraMode.cinematic:
        return EnhanceMode.cinematic;
      case CameraMode.portrait:
        return EnhanceMode.portrait;
      default:
        return null;
    }
  }
}

enum GridStyle { off, thirds, golden }

enum AspectGuide { full, r43, r169, r11 }

extension _AspectGuideExt on AspectGuide {
  String get label {
    switch (this) {
      case AspectGuide.full:
        return 'FULL';
      case AspectGuide.r43:
        return '4:3';
      case AspectGuide.r169:
        return '16:9';
      case AspectGuide.r11:
        return '1:1';
    }
  }
}

class ProCameraScreen extends StatefulWidget {
  final CameraMode initialMode;
  const ProCameraScreen({super.key, this.initialMode = CameraMode.photo});

  @override
  State<ProCameraScreen> createState() => _ProCameraScreenState();
}

class _ProCameraScreenState extends State<ProCameraScreen> {
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  DeviceCameraCapabilities? _caps;

  int _cameraIdx = 0;
  late CameraMode _mode;
  ResolutionPreset _resolution = ResolutionPreset.high;
  GridStyle _grid = GridStyle.thirds;
  AspectGuide _aspectGuide = AspectGuide.full;
  int _timerSeconds = 0;
  FlashMode _flashMode = FlashMode.off;

  double _zoom = 1.0;
  double _ev = 0.0;
  bool _exposureLocked = false;
  bool _focusLocked = false;

  bool _showFilters = false;
  int _selectedFilterIdx = 0;
  double _filterIntensity = 0.85;

  bool _busy = false;
  bool _isRecording = false;
  int _recordingSeconds = 0;
  Timer? _recTimer;
  int _countdown = 0;

  Offset? _focusTapPos;
  Timer? _focusHideTimer;
  String? _error;

  static const _resOptions = <String, ResolutionPreset>{
    'HD': ResolutionPreset.high,
    'FHD': ResolutionPreset.veryHigh,
    'UHD': ResolutionPreset.ultraHigh,
    'MAX': ResolutionPreset.max,
  };

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _initCameras();
  }

  Future<void> _initCameras() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() => _error = 'لم يتم العثور على كاميرا متاحة على هذا الجهاز.');
        return;
      }
      await _startController(_cameraIdx);
    } catch (e) {
      setState(() => _error = 'تعذر تشغيل الكاميرا: $e');
    }
  }

  Future<void> _startController(int index) async {
    final old = _controller;
    final ctrl = CameraController(
      _cameras[index],
      _resolution,
      enableAudio: _mode == CameraMode.video,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    await old?.dispose();
    try {
      await ctrl.initialize();
    } catch (_) {
      // Fallback safely if max/ultraHigh is unsupported on a budget device.
      final fallback = CameraController(
        _cameras[index],
        ResolutionPreset.high,
        enableAudio: false,
      );
      await fallback.initialize();
      await _finishInit(fallback, index, ResolutionPreset.high);
      return;
    }
    await _finishInit(ctrl, index, _resolution);
  }

  Future<void> _finishInit(
    CameraController ctrl,
    int index,
    ResolutionPreset appliedRes,
  ) async {
    final caps = await DeviceCameraCapabilities.detect(ctrl, _cameras);
    if (!mounted) return;
    setState(() {
      _controller = ctrl;
      _caps = caps;
      _cameraIdx = index;
      _resolution = appliedRes;
      _zoom = caps.minZoom;
      _ev = 0.0;
      _flashMode = FlashMode.off;
      _exposureLocked = false;
      _focusLocked = false;
    });
  }

  Future<void> _onTapFocus(TapDownDetails details, BoxConstraints c) async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    final relX = (details.localPosition.dx / c.maxWidth).clamp(0.0, 1.0);
    final relY = (details.localPosition.dy / c.maxHeight).clamp(0.0, 1.0);

    try {
      await ctrl.setFocusPoint(Offset(relX, relY));
      await ctrl.setExposurePoint(Offset(relX, relY));
    } catch (_) {}

    HapticFeedback.selectionClick();
    _focusHideTimer?.cancel();
    setState(() => _focusTapPos = details.localPosition);
    _focusHideTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _focusTapPos = null);
    });
  }

  Future<void> _cycleFlash() async {
    final ctrl = _controller;
    if (ctrl == null || _caps?.supportsFlash != true) return;
    const order = [
      FlashMode.off,
      FlashMode.auto,
      FlashMode.always,
      FlashMode.torch,
    ];
    final next = order[(order.indexOf(_flashMode) + 1) % order.length];
    try {
      await ctrl.setFlashMode(next);
      setState(() => _flashMode = next);
    } catch (_) {}
  }

  IconData get _flashIcon {
    switch (_flashMode) {
      case FlashMode.off:
        return Icons.flash_off;
      case FlashMode.auto:
        return Icons.flash_auto;
      case FlashMode.always:
        return Icons.flash_on;
      case FlashMode.torch:
        return Icons.highlight;
    }
  }

  Future<void> _changeResolution(ResolutionPreset preset) async {
    if (preset == _resolution || _isRecording) return;
    setState(() => _resolution = preset);
    await _startController(_cameraIdx);
  }

  Future<void> _switchMode(CameraMode nextMode) async {
    if (_isRecording || nextMode == _mode) return;
    final needsReinit =
        (nextMode == CameraMode.video) != (_mode == CameraMode.video);
    setState(() {
      _mode = nextMode;
      if (nextMode == CameraMode.cinematic && _selectedFilterIdx == 0) {
        _selectedFilterIdx = 1; // Cinematic preset
        _showFilters = true;
      }
    });
    if (needsReinit) {
      await _startController(_cameraIdx);
    }
  }

  Future<void> _toggleVideoRecording() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (_isRecording) {
      try {
        final file = await ctrl.stopVideoRecording();
        _recTimer?.cancel();
        setState(() {
          _isRecording = false;
          _recordingSeconds = 0;
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم حفظ الفيديو: ${file.name}')),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إيقاف الفيديو: $e')),
        );
      }
    } else {
      try {
        await ctrl.startVideoRecording();
        HapticFeedback.mediumImpact();
        setState(() {
          _isRecording = true;
          _recordingSeconds = 0;
        });
        _recTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _recordingSeconds++);
        });
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر بدء تسجيل الفيديو: $e')),
        );
      }
    }
  }

  Future<void> _handleShutter() async {
    if (_mode == CameraMode.video) {
      await _toggleVideoRecording();
      return;
    }
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || _busy) return;

    final repo = context.read<PhotoRepository>();
    setState(() => _busy = true);
    try {
      if (_timerSeconds > 0) {
        for (int s = _timerSeconds; s > 0; s--) {
          if (!mounted) return;
          setState(() => _countdown = s);
          await Future<void>.delayed(const Duration(seconds: 1));
        }
        if (!mounted) return;
        setState(() => _countdown = 0);
      }

      HapticFeedback.heavyImpact();

      if (_mode == CameraMode.burst) {
        for (int i = 0; i < 3; i++) {
          final xf = await ctrl.takePicture();
          await repo.saveCapturedOriginal(xf.path);
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم التقاط 3 صور متتالية وحفظها في المعرض.'),
          ),
        );
        return;
      }

      final xFile = await ctrl.takePicture();
      final item = await repo.saveCapturedOriginal(xFile.path);

      // Automatically bake selected mode/filter into a separate enhanced version.
      final hasFilter = _selectedFilterIdx > 0;
      final enhanceMode = _mode.enhanceMode;
      List<double>? bakedMatrix;
      if (hasFilter) {
        bakedMatrix =
            auraFilterPresets[_selectedFilterIdx].blendedMatrix(_filterIntensity);
      }

      if (enhanceMode != null || bakedMatrix != null) {
        final rawBytes = await File(item.originalPath).readAsBytes();
        final outBytes = enhanceMode != null
            ? await OnDeviceProcessor.enhanceByMode(
                rawBytes: rawBytes,
                mode: enhanceMode,
                filterMatrix: bakedMatrix,
              )
            : await OnDeviceProcessor.bakeFilterMatrix(
                rawBytes: rawBytes,
                matrix: bakedMatrix!,
              );
        final version = await repo.saveDerivedBytes(
          parent: item,
          bytes: outBytes,
          label: enhanceMode != null
              ? _mode.labelAr
              : auraFilterPresets[_selectedFilterIdx].labelAr,
          engine: 'on_device_computational',
        );
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SmartEnhanceScreen(
              photo: item.copyWithVersion(version),
            ),
          ),
        );
        return;
      }

      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SmartEnhanceScreen(photo: item)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل الالتقاط: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String get _formattedRecTime {
    final m = (_recordingSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_recordingSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _recTimer?.cancel();
    _focusHideTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('AURA PRO CAMERA')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(_error!, textAlign: TextAlign.center),
          ),
        ),
      );
    }

    final ctrl = _controller;
    final caps = _caps;
    if (ctrl == null || !ctrl.value.isInitialized || caps == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final activePreset = auraFilterPresets[_selectedFilterIdx];
    final previewWidget = _selectedFilterIdx == 0
        ? CameraPreview(ctrl)
        : ColorFiltered(
            colorFilter: ColorFilter.matrix(
              activePreset.blendedMatrix(_filterIntensity),
            ),
            child: CameraPreview(ctrl),
          );

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // TOP CONTROL BAR
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                    onPressed: _isRecording ? null : () => Navigator.pop(context),
                  ),
                  if (caps.supportsFlash)
                    IconButton(
                      icon: Icon(_flashIcon, size: 22),
                      onPressed: _cycleFlash,
                    ),
                  PopupMenuButton<ResolutionPreset>(
                    tooltip: 'Resolution',
                    onSelected: _changeResolution,
                    itemBuilder: (_) => _resOptions.entries
                        .map(
                          (e) => PopupMenuItem(
                            value: e.value,
                            child: Text(e.key),
                          ),
                        )
                        .toList(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AuraTheme.glassBorder),
                      ),
                      child: Text(
                        _resOptions.entries
                            .firstWhere(
                              (e) => e.value == _resolution,
                              orElse: () => const MapEntry(
                                'HD',
                                ResolutionPreset.high,
                              ),
                            )
                            .key,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AuraTheme.skyLight,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () {
                      const values = AspectGuide.values;
                      setState(() {
                        _aspectGuide = values[
                            (values.indexOf(_aspectGuide) + 1) % values.length];
                      });
                    },
                    child: Text(
                      _aspectGuide.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _grid == GridStyle.off ? Icons.grid_off : Icons.grid_on,
                      size: 20,
                      color: _grid == GridStyle.off
                          ? Colors.white70
                          : AuraTheme.skyAccent,
                    ),
                    onPressed: () {
                      final next = GridStyle.values[
                          (GridStyle.values.indexOf(_grid) + 1) %
                              GridStyle.values.length];
                      setState(() => _grid = next);
                    },
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    onPressed: () {
                      final next = _timerSeconds == 0
                          ? 3
                          : (_timerSeconds == 3
                              ? 5
                              : (_timerSeconds == 5 ? 10 : 0));
                      setState(() => _timerSeconds = next);
                    },
                    child: Text(
                      _timerSeconds == 0 ? '⏱' : '${_timerSeconds}s',
                      style: TextStyle(
                        color: _timerSeconds == 0
                            ? Colors.white70
                            : AuraTheme.skyAccent,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.filter_vintage_outlined,
                      size: 22,
                      color: _showFilters ? AuraTheme.skyAccent : Colors.white,
                    ),
                    onPressed: () =>
                        setState(() => _showFilters = !_showFilters),
                  ),
                ],
              ),
            ),

            // LIVE PREVIEW
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return GestureDetector(
                    onTapDown: (d) => _onTapFocus(d, constraints),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: previewWidget,
                        ),
                        if (_grid != GridStyle.off)
                          CustomPaint(painter: _GridPainter(_grid)),
                        if (_aspectGuide != AspectGuide.full)
                          CustomPaint(
                            painter: _AspectMaskPainter(_aspectGuide),
                          ),
                        if (_isRecording)
                          Positioned(
                            top: 12,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'REC $_formattedRecTime',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        // Scene hint pill
                        Positioned(
                          top: _isRecording ? 44 : 12,
                          left: 16,
                          right: 16,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: AuraTheme.glassBorder,
                                ),
                              ),
                              child: Text(
                                _mode.hintAr,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AuraTheme.skyLight,
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Tap-to-focus animated reticle
                        if (_focusTapPos != null)
                          Positioned(
                            left: _focusTapPos!.dx - 28,
                            top: _focusTapPos!.dy - 28,
                            child: Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: AuraTheme.skyAccent,
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        // Countdown overlay
                        if (_countdown > 0)
                          Center(
                            child: Text(
                              '$_countdown',
                              style: const TextStyle(
                                fontSize: 82,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // LIVE FILTER STRIP
            if (_showFilters) ...[
              const SizedBox(height: 6),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: auraFilterPresets.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final preset = auraFilterPresets[i];
                    final selected = i == _selectedFilterIdx;
                    return ChoiceChip(
                      label: Text(preset.labelAr),
                      selected: selected,
                      onSelected: (_) => setState(() => _selectedFilterIdx = i),
                      selectedColor: AuraTheme.skyAccent,
                      labelStyle: TextStyle(
                        color: selected ? Colors.black : Colors.white,
                        fontSize: 12,
                      ),
                    );
                  },
                ),
              ),
              if (_selectedFilterIdx > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      const Text('الشدة', style: TextStyle(fontSize: 11)),
                      Expanded(
                        child: Slider(
                          value: _filterIntensity,
                          min: 0.1,
                          max: 1.0,
                          onChanged: (v) =>
                              setState(() => _filterIntensity = v),
                        ),
                      ),
                    ],
                  ),
                ),
            ],

            // PRO MANUAL / ZOOM / EV CONTROLS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_mode == CameraMode.pro && caps.supportsExposure)
                    Row(
                      children: [
                        const Text('EV', style: TextStyle(fontSize: 11)),
                        Expanded(
                          child: Slider(
                            value: _ev,
                            min: caps.minExposureOffset,
                            max: caps.maxExposureOffset,
                            onChanged: (v) async {
                              await ctrl.setExposureOffset(v);
                              setState(() => _ev = v);
                            },
                          ),
                        ),
                        IconButton(
                          tooltip: 'AE Lock',
                          icon: Icon(
                            _exposureLocked ? Icons.lock : Icons.lock_open,
                            size: 18,
                            color: _exposureLocked
                                ? AuraTheme.skyAccent
                                : Colors.white70,
                          ),
                          onPressed: () async {
                            final next = !_exposureLocked;
                            await ctrl.setExposureMode(
                              next ? ExposureMode.locked : ExposureMode.auto,
                            );
                            setState(() => _exposureLocked = next);
                          },
                        ),
                        IconButton(
                          tooltip: 'AF Lock',
                          icon: Icon(
                            Icons.center_focus_strong,
                            size: 18,
                            color: _focusLocked
                                ? AuraTheme.skyAccent
                                : Colors.white70,
                          ),
                          onPressed: () async {
                            final next = !_focusLocked;
                            await ctrl.setFocusMode(
                              next ? FocusMode.locked : FocusMode.auto,
                            );
                            setState(() => _focusLocked = next);
                          },
                        ),
                      ],
                    ),
                  if (caps.supportsZoom)
                    Row(
                      children: [
                        Text(
                          '${_zoom.toStringAsFixed(1)}x',
                          style: const TextStyle(fontSize: 11),
                        ),
                        Expanded(
                          child: Slider(
                            value: _zoom,
                            min: caps.minZoom,
                            max: caps.maxZoom.clamp(1.0, 8.0),
                            onChanged: (v) async {
                              await ctrl.setZoomLevel(v);
                              setState(() => _zoom = v);
                            },
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),

            // MODES CAROUSEL
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: CameraMode.values.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, i) {
                  final m = CameraMode.values[i];
                  final active = m == _mode;
                  return GestureDetector(
                    onTap: () => _switchMode(m),
                    child: Center(
                      child: Text(
                        m.labelAr,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              active ? FontWeight.bold : FontWeight.normal,
                          color:
                              active ? AuraTheme.skyAccent : Colors.white60,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // BOTTOM SHUTTER ROW
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 28),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.auto_fix_high,
                      color: _mode.enhanceMode != null
                          ? AuraTheme.skyAccent
                          : Colors.white70,
                    ),
                    onPressed: () =>
                        setState(() => _showFilters = !_showFilters),
                  ),
                  GestureDetector(
                    onTap: _handleShutter,
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _mode == CameraMode.video
                              ? Colors.redAccent
                              : AuraTheme.skyAccent,
                          width: 4,
                        ),
                      ),
                      padding: const EdgeInsets.all(5),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: _isRecording
                              ? BoxShape.rectangle
                              : BoxShape.circle,
                          borderRadius:
                              _isRecording ? BorderRadius.circular(8) : null,
                          color: _mode == CameraMode.video
                              ? Colors.red
                              : (_busy ? Colors.white38 : Colors.white),
                        ),
                      ),
                    ),
                  ),
                  if (_cameras.length > 1)
                    IconButton(
                      icon: const Icon(Icons.cameraswitch, size: 30),
                      onPressed: _isRecording
                          ? null
                          : () {
                              final next = (_cameraIdx + 1) % _cameras.length;
                              _startController(next);
                            },
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  final GridStyle style;
  _GridPainter(this.style);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    final ratios =
        style == GridStyle.golden ? [0.382, 0.618] : [1 / 3, 2 / 3];
    for (final r in ratios) {
      canvas.drawLine(
        Offset(size.width * r, 0),
        Offset(size.width * r, size.height),
        paint,
      );
      canvas.drawLine(
        Offset(0, size.height * r),
        Offset(size.width, size.height * r),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.style != style;
}

class _AspectMaskPainter extends CustomPainter {
  final AspectGuide guide;
  _AspectMaskPainter(this.guide);

  @override
  void paint(Canvas canvas, Size size) {
    double targetRatio;
    switch (guide) {
      case AspectGuide.r43:
        targetRatio = 3 / 4;
        break;
      case AspectGuide.r169:
        targetRatio = 9 / 16;
        break;
      case AspectGuide.r11:
        targetRatio = 1.0;
        break;
      case AspectGuide.full:
        return;
    }
    final maskPaint = Paint()..color = Colors.black.withValues(alpha: 0.6);
    final currentRatio = size.width / size.height;
    if (currentRatio > targetRatio) {
      final w = size.height * targetRatio;
      final pad = (size.width - w) / 2;
      canvas.drawRect(Rect.fromLTWH(0, 0, pad, size.height), maskPaint);
      canvas.drawRect(
        Rect.fromLTWH(size.width - pad, 0, pad, size.height),
        maskPaint,
      );
    } else {
      final h = size.width / targetRatio;
      final pad = (size.height - h) / 2;
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, pad), maskPaint);
      canvas.drawRect(
        Rect.fromLTWH(0, size.height - pad, size.width, pad),
        maskPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AspectMaskPainter oldDelegate) =>
      oldDelegate.guide != guide;
}
