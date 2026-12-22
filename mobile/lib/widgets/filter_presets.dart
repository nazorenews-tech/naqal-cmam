class CinematicFilterPreset {
  final String id;
  final String labelEn;
  final String labelAr;
  final List<double> matrix;

  const CinematicFilterPreset({
    required this.id,
    required this.labelEn,
    required this.labelAr,
    required this.matrix,
  });

  String label(bool isAr) => isAr ? labelAr : labelEn;

  /// Linearly blends identity matrix with this preset based on intensity [0..1].
  List<double> blendedMatrix(double intensity) {
    const identity = <double>[
      1, 0, 0, 0, 0,
      0, 1, 0, 0, 0,
      0, 0, 1, 0, 0,
      0, 0, 0, 1, 0,
    ];
    final t = intensity.clamp(0.0, 1.0);
    return List<double>.generate(
      20,
      (i) => identity[i] + (matrix[i] - identity[i]) * t,
    );
  }
}

const List<CinematicFilterPreset> auraFilterPresets = [
  CinematicFilterPreset(
    id: 'natural',
    labelEn: 'Natural',
    labelAr: 'طبيعي',
    matrix: [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'cinematic',
    labelEn: 'Cinematic',
    labelAr: 'سينمائي',
    matrix: [1.08, 0, 0, 0, -6, 0, 1.02, 0, 0, -2, 0, 0, 1.14, 0, 8, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'teal_orange',
    labelEn: 'Teal & Orange',
    labelAr: 'تيل وبرتقالي',
    matrix: [1.14, 0.04, -0.05, 0, 6, -0.02, 1.02, 0.04, 0, 0, -0.06, 0.06, 1.18, 0, 8, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'film',
    labelEn: 'Film',
    labelAr: 'فيلم',
    matrix: [1.05, 0.04, 0, 0, 6, 0, 1.03, 0.02, 0, 4, 0, 0.02, 0.92, 0, 10, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'vintage',
    labelEn: 'Vintage',
    labelAr: 'كلاسيكي',
    matrix: [1.08, 0.14, 0.05, 0, 8, 0.04, 0.96, 0.05, 0, 4, 0.02, 0.04, 0.78, 0, -4, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'warm',
    labelEn: 'Golden Warm',
    labelAr: 'دافئ ذهبي',
    matrix: [1.12, 0.02, 0, 0, 10, 0, 1.03, 0, 0, 4, 0, 0, 0.88, 0, -8, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'cool',
    labelEn: 'Arctic Cool',
    labelAr: 'بارد نقي',
    matrix: [0.90, 0, 0, 0, -4, 0, 1.02, 0.02, 0, 0, 0, 0.03, 1.15, 0, 12, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'night_pro',
    labelEn: 'Night Pro',
    labelAr: 'ليلي احترافي',
    matrix: [1.15, 0, 0, 0, 12, 0, 1.15, 0, 0, 12, 0, 0, 1.24, 0, 16, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'landscape',
    labelEn: 'Landscape Vivid',
    labelAr: 'مناظر زاهية',
    matrix: [1.14, -0.04, -0.02, 0, -4, -0.02, 1.16, -0.02, 0, -2, -0.02, -0.02, 1.18, 0, 2, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'portrait_soft',
    labelEn: 'Portrait Soft',
    labelAr: 'بورتريه ناعم',
    matrix: [1.06, 0.03, 0, 0, 8, 0, 1.03, 0.02, 0, 6, 0, 0, 1.00, 0, 4, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'bw',
    labelEn: 'Monochrome',
    labelAr: 'أبيض وأسود',
    matrix: [0.33, 0.59, 0.08, 0, 0, 0.33, 0.59, 0.08, 0, 0, 0.33, 0.59, 0.08, 0, 0, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'dramatic',
    labelEn: 'Dramatic',
    labelAr: 'درامي',
    matrix: [1.24, 0, 0, 0, -22, 0, 1.18, 0, 0, -22, 0, 0, 1.22, 0, -18, 0, 0, 0, 1, 0],
  ),
];
