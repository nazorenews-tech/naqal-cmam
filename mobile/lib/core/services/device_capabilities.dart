import 'package:camera/camera.dart';

class DeviceCameraCapabilities {
  final double minZoom;
  final double maxZoom;
  final double minExposureOffset;
  final double maxExposureOffset;
  final bool supportsFlash;
  final bool supportsAutoFocus;
  final bool hasFrontCamera;
  final bool hasBackCamera;

  const DeviceCameraCapabilities({
    required this.minZoom,
    required this.maxZoom,
    required this.minExposureOffset,
    required this.maxExposureOffset,
    required this.supportsFlash,
    required this.supportsAutoFocus,
    required this.hasFrontCamera,
    required this.hasBackCamera,
  });

  bool get supportsZoom => maxZoom > minZoom;
  bool get supportsExposure => maxExposureOffset > minExposureOffset;

  Map<String, dynamic> toJson() => {
        'min_zoom': minZoom,
        'max_zoom': maxZoom,
        'min_exposure_offset': minExposureOffset,
        'max_exposure_offset': maxExposureOffset,
        'supports_flash': supportsFlash,
        'supports_autofocus': supportsAutoFocus,
        'has_front_camera': hasFrontCamera,
        'has_back_camera': hasBackCamera,
      };

  static Future<DeviceCameraCapabilities> detect(
    CameraController controller,
    List<CameraDescription> allCameras,
  ) async {
    double minZoom = 1.0;
    double maxZoom = 1.0;
    double minEv = 0.0;
    double maxEv = 0.0;

    try {
      minZoom = await controller.getMinZoomLevel();
      maxZoom = await controller.getMaxZoomLevel();
    } catch (_) {}

    try {
      minEv = await controller.getMinExposureOffset();
      maxEv = await controller.getMaxExposureOffset();
    } catch (_) {}

    final isBack = controller.description.lensDirection == CameraLensDirection.back;
    return DeviceCameraCapabilities(
      minZoom: minZoom,
      maxZoom: maxZoom,
      minExposureOffset: minEv,
      maxExposureOffset: maxEv,
      supportsFlash: isBack,
      supportsAutoFocus: true,
      hasFrontCamera:
          allCameras.any((c) => c.lensDirection == CameraLensDirection.front),
      hasBackCamera:
          allCameras.any((c) => c.lensDirection == CameraLensDirection.back),
    );
  }
}
