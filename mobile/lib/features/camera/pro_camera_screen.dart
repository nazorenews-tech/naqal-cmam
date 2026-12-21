import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/device_capabilities.dart';
import '../../core/services/photo_repository.dart';
import '../../core/theme/aura_theme.dart';
import '../enhance/smart_enhance_screen.dart';

class ProCameraScreen extends StatefulWidget {
  const ProCameraScreen({super.key});

  @override
  State<ProCameraScreen> createState() => _ProCameraScreenState();
}

class _ProCameraScreenState extends State<ProCameraScreen> {
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  DeviceCameraCapabilities? _caps;
  int _cameraIdx = 0;
  bool _showGrid = false;
  int _timerSeconds = 0;
  FlashMode _flashMode = FlashMode.off;
  double _zoom = 1.0;
  double _ev = 0.0;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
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
      ResolutionPreset.high,
      enableAudio: false,
    );
    await old?.dispose();
    await ctrl.initialize();
    final caps = await DeviceCameraCapabilities.detect(ctrl, _cameras);
    if (!mounted) return;
    setState(() {
      _controller = ctrl;
      _caps = caps;
      _cameraIdx = index;
      _zoom = caps.minZoom;
      _ev = 0.0;
      _flashMode = FlashMode.off;
    });
  }

  Future<void> _capture() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || _busy) return;
    setState(() => _busy = true);
    try {
      if (_timerSeconds > 0) {
        await Future<void>.delayed(Duration(seconds: _timerSeconds));
      }
      final xFile = await ctrl.takePicture();
      if (!mounted) return;
      final repo = context.read<PhotoRepository>();
      final item = await repo.saveCapturedOriginal(xFile.path);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SmartEnhanceScreen(photo: item)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل التقاط الصورة: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('PRO CAMERA')),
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
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            CameraPreview(ctrl),
            if (_showGrid) CustomPaint(painter: _GridPainter()),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Row(
                    children: [
                      if (caps.supportsFlash)
                        IconButton(
                          icon: Icon(
                            _flashMode == FlashMode.off
                                ? Icons.flash_off
                                : Icons.flash_on,
                          ),
                          onPressed: () async {
                            final next = _flashMode == FlashMode.off
                                ? FlashMode.auto
                                : FlashMode.off;
                            await ctrl.setFlashMode(next);
                            setState(() => _flashMode = next);
                          },
                        ),
                      IconButton(
                        icon: Icon(_showGrid ? Icons.grid_on : Icons.grid_off),
                        onPressed: () => setState(() => _showGrid = !_showGrid),
                      ),
                      TextButton(
                        onPressed: () {
                          final next = _timerSeconds == 0
                              ? 3
                              : (_timerSeconds == 3 ? 10 : 0);
                          setState(() => _timerSeconds = next);
                        },
                        child: Text(
                          _timerSeconds == 0 ? 'OFF' : '${_timerSeconds}s',
                          style: const TextStyle(color: AuraTheme.skyLight),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 110,
              left: 20,
              right: 20,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (caps.supportsExposure)
                    Row(
                      children: [
                        const Text('EV', style: TextStyle(fontSize: 12)),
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
                      ],
                    ),
                  if (caps.supportsZoom)
                    Row(
                      children: [
                        Text('${_zoom.toStringAsFixed(1)}x',
                            style: const TextStyle(fontSize: 12)),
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
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  const SizedBox(width: 48),
                  GestureDetector(
                    onTap: _capture,
                    child: Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AuraTheme.skyAccent, width: 4),
                        color: _busy ? Colors.white38 : Colors.white,
                      ),
                    ),
                  ),
                  if (_cameras.length > 1)
                    IconButton(
                      icon: const Icon(Icons.cameraswitch, size: 32),
                      onPressed: () {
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
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    for (int i = 1; i <= 2; i++) {
      canvas.drawLine(
        Offset(size.width * i / 3, 0),
        Offset(size.width * i / 3, size.height),
        paint,
      );
      canvas.drawLine(
        Offset(0, size.height * i / 3),
        Offset(size.width, size.height * i / 3),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
