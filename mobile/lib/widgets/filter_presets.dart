class CinematicFilterPreset {
  final String id;
  final String label;
  final List<double> matrix;

  const CinematicFilterPreset({
    required this.id,
    required this.label,
    required this.matrix,
  });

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
    label: 'Natural',
    matrix: [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'cinematic',
    label: 'Cinematic',
    matrix: [1.08, 0, 0, 0, -6, 0, 1.02, 0, 0, -2, 0, 0, 1.12, 0, 6, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'film',
    label: 'Film',
    matrix: [1.05, 0.03, 0, 0, 4, 0, 1.03, 0, 0, 2, 0, 0, 0.94, 0, 8, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'vintage',
    label: 'Vintage',
    matrix: [1.08, 0.12, 0.05, 0, 8, 0.04, 0.96, 0.04, 0, 2, 0.02, 0.04, 0.80, 0, -4, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'warm',
    label: 'Warm',
    matrix: [1.10, 0, 0, 0, 8, 0, 1.02, 0, 0, 2, 0, 0, 0.90, 0, -6, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'cool',
    label: 'Cool',
    matrix: [0.92, 0, 0, 0, -4, 0, 1.02, 0, 0, 0, 0, 0, 1.12, 0, 10, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'bw',
    label: 'Black & White',
    matrix: [0.33, 0.59, 0.08, 0, 0, 0.33, 0.59, 0.08, 0, 0, 0.33, 0.59, 0.08, 0, 0, 0, 0, 0, 1, 0],
  ),
  CinematicFilterPreset(
    id: 'dramatic',
    label: 'Dramatic',
    matrix: [1.22, 0, 0, 0, -22, 0, 1.18, 0, 0, -22, 0, 0, 1.20, 0, -18, 0, 0, 0, 1, 0],
  ),
];
