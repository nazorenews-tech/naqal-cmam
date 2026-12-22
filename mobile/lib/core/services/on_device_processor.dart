import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

enum EnhanceMode { smart, night, hdr, cinematic, portrait }

class ManualAdjustParams {
  final Uint8List rawBytes;
  final double brightness; // 0.6 .. 1.5
  final double contrast; // 0.6 .. 1.5
  final double saturation; // 0.0 .. 1.8
  final double warmth; // -1.0 .. 1.0
  final double vignette; // 0.0 .. 1.0
  final int rotateQuarterTurns; // 0, 1, 2, 3
  final List<double>? filterMatrix; // 20-element blended matrix

  const ManualAdjustParams({
    required this.rawBytes,
    this.brightness = 1.0,
    this.contrast = 1.0,
    this.saturation = 1.0,
    this.warmth = 0.0,
    this.vignette = 0.0,
    this.rotateQuarterTurns = 0,
    this.filterMatrix,
  });
}

class _ModeRequest {
  final Uint8List rawBytes;
  final EnhanceMode mode;
  final List<double>? filterMatrix;
  const _ModeRequest(this.rawBytes, this.mode, this.filterMatrix);
}

class OnDeviceProcessor {
  static Future<Uint8List> enhanceByMode({
    required Uint8List rawBytes,
    required EnhanceMode mode,
    List<double>? filterMatrix,
  }) {
    return compute(
      _runModeEnhance,
      _ModeRequest(rawBytes, mode, filterMatrix),
    );
  }

  static Future<Uint8List> applyManual(ManualAdjustParams params) {
    return compute(_runManualAdjust, params);
  }

  static Future<Uint8List> bakeFilterMatrix({
    required Uint8List rawBytes,
    required List<double> matrix,
  }) {
    return compute(
      _runManualAdjust,
      ManualAdjustParams(rawBytes: rawBytes, filterMatrix: matrix),
    );
  }
}

void _applyColorMatrixInPlace(img.Image image, List<double> m) {
  for (final pixel in image) {
    final r = pixel.r;
    final g = pixel.g;
    final b = pixel.b;
    final nr = (m[0] * r + m[1] * g + m[2] * b + m[4]).clamp(0, 255);
    final ng = (m[5] * r + m[6] * g + m[7] * b + m[9]).clamp(0, 255);
    final nb = (m[10] * r + m[11] * g + m[12] * b + m[14]).clamp(0, 255);
    pixel
      ..r = nr
      ..g = ng
      ..b = nb;
  }
}

void _applyVignetteInPlace(img.Image image, double strength) {
  if (strength <= 0.01) return;
  final cx = image.width / 2.0;
  final cy = image.height / 2.0;
  final maxDistSq = cx * cx + cy * cy;
  for (final pixel in image) {
    final dx = pixel.x - cx;
    final dy = pixel.y - cy;
    final distRatio = (dx * dx + dy * dy) / maxDistSq;
    final factor = (1.0 - distRatio * strength * 0.72).clamp(0.25, 1.0);
    pixel
      ..r = (pixel.r * factor).clamp(0, 255)
      ..g = (pixel.g * factor).clamp(0, 255)
      ..b = (pixel.b * factor).clamp(0, 255);
  }
}

double _estimateMeanLuma(img.Image image) {
  double total = 0;
  int count = 0;
  final sx = (image.width / 48).ceil().clamp(1, 32);
  final sy = (image.height / 48).ceil().clamp(1, 32);
  for (int y = 0; y < image.height; y += sy) {
    for (int x = 0; x < image.width; x += sx) {
      final p = image.getPixel(x, y);
      total += 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
      count++;
    }
  }
  return count == 0 ? 128.0 : total / count;
}

Uint8List _runModeEnhance(_ModeRequest req) {
  final decoded = img.decodeImage(req.rawBytes);
  if (decoded == null) throw Exception('تعذر قراءة الصورة.');
  img.Image work = img.bakeOrientation(decoded);
  final meanLuma = _estimateMeanLuma(work);

  switch (req.mode) {
    case EnhanceMode.smart:
      double brightness = 1.04;
      double gamma = 1.0;
      if (meanLuma < 85) {
        brightness = (1.0 + (85 - meanLuma) / 145.0).clamp(1.10, 1.48);
        gamma = 0.84;
      } else if (meanLuma > 185) {
        brightness = (1.0 - (meanLuma - 185) / 260.0).clamp(0.88, 0.98);
      }
      work = img.adjustColor(
        work,
        brightness: brightness,
        contrast: 1.09,
        saturation: 1.08,
        gamma: gamma,
      );
      break;

    case EnhanceMode.night:
      // Strong low-light shadow lift + cool noise balance.
      final boost = (1.0 + (120 - meanLuma).clamp(0, 100) / 120.0).clamp(1.18, 1.65);
      work = img.adjustColor(
        work,
        brightness: boost,
        contrast: 1.12,
        saturation: 1.04,
        gamma: 0.76,
      );
      break;

    case EnhanceMode.hdr:
      // Computational HDR tone-mapping curve: lifts shadows while taming highlights.
      work = img.adjustColor(
        work,
        brightness: meanLuma < 105 ? 1.16 : 1.02,
        contrast: 1.18,
        saturation: 1.14,
        gamma: 0.82,
      );
      for (final p in work) {
        p
          ..r = (math.pow(p.r / 255.0, 0.90) * 255.0).clamp(0, 255)
          ..g = (math.pow(p.g / 255.0, 0.90) * 255.0).clamp(0, 255)
          ..b = (math.pow(p.b / 255.0, 0.90) * 255.0).clamp(0, 255);
      }
      break;

    case EnhanceMode.cinematic:
      work = img.adjustColor(
        work,
        brightness: 0.98,
        contrast: 1.16,
        saturation: 1.08,
        gamma: 0.96,
      );
      _applyColorMatrixInPlace(work, const [
        1.08, 0.02, -0.04, 0, 4,
        0, 1.01, 0.02, 0, 0,
        -0.04, 0.03, 1.15, 0, 8,
        0, 0, 0, 1, 0,
      ]);
      _applyVignetteInPlace(work, 0.35);
      break;

    case EnhanceMode.portrait:
      // Gentle face-friendly brightness + soft radial vignette.
      work = img.adjustColor(
        work,
        brightness: meanLuma < 110 ? 1.10 : 1.03,
        contrast: 1.05,
        saturation: 1.05,
        gamma: 0.92,
      );
      _applyVignetteInPlace(work, 0.22);
      break;
  }

  if (req.filterMatrix != null) {
    _applyColorMatrixInPlace(work, req.filterMatrix!);
  }

  return Uint8List.fromList(img.encodeJpg(work, quality: 94));
}

Uint8List _runManualAdjust(ManualAdjustParams params) {
  final decoded = img.decodeImage(params.rawBytes);
  if (decoded == null) throw Exception('تعذر قراءة الصورة.');
  img.Image work = img.bakeOrientation(decoded);

  if (params.rotateQuarterTurns % 4 != 0) {
    work = img.copyRotate(work, angle: (params.rotateQuarterTurns % 4) * 90);
  }

  work = img.adjustColor(
    work,
    brightness: params.brightness,
    contrast: params.contrast,
    saturation: params.saturation,
  );

  if (params.warmth.abs() > 0.02) {
    final w = params.warmth * 22.0;
    for (final p in work) {
      p
        ..r = (p.r + w).clamp(0, 255)
        ..b = (p.b - w).clamp(0, 255);
    }
  }

  if (params.filterMatrix != null) {
    _applyColorMatrixInPlace(work, params.filterMatrix!);
  }

  if (params.vignette > 0.01) {
    _applyVignetteInPlace(work, params.vignette);
  }

  return Uint8List.fromList(img.encodeJpg(work, quality: 94));
}
