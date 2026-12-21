class PhotoVersion {
  final String path;
  final String label;
  final String engine;
  final DateTime createdAt;

  const PhotoVersion({
    required this.path,
    required this.label,
    required this.engine,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'path': path,
        'label': label,
        'engine': engine,
        'createdAt': createdAt.toIso8601String(),
      };

  factory PhotoVersion.fromJson(Map<String, dynamic> json) => PhotoVersion(
        path: json['path'] as String,
        label: json['label'] as String,
        engine: json['engine'] as String? ?? 'original',
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class PhotoItem {
  final String id;
  final String originalPath;
  final DateTime createdAt;
  final bool isFavorite;
  final List<PhotoVersion> versions;

  const PhotoItem({
    required this.id,
    required this.originalPath,
    required this.createdAt,
    this.isFavorite = false,
    this.versions = const [],
  });

  /// Always returns the latest version path, or the untouched original path.
  String get latestPath => versions.isEmpty ? originalPath : versions.last.path;

  PhotoItem copyWithVersion(PhotoVersion version) {
    return PhotoItem(
      id: id,
      originalPath: originalPath,
      createdAt: createdAt,
      isFavorite: isFavorite,
      versions: [...versions, version],
    );
  }

  PhotoItem toggleFavorite() {
    return PhotoItem(
      id: id,
      originalPath: originalPath,
      createdAt: createdAt,
      isFavorite: !isFavorite,
      versions: versions,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'originalPath': originalPath,
        'createdAt': createdAt.toIso8601String(),
        'isFavorite': isFavorite,
        'versions': versions.map((v) => v.toJson()).toList(),
      };

  factory PhotoItem.fromJson(Map<String, dynamic> json) => PhotoItem(
        id: json['id'] as String,
        originalPath: json['originalPath'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        isFavorite: json['isFavorite'] as bool? ?? false,
        versions: (json['versions'] as List<dynamic>? ?? [])
            .map((e) => PhotoVersion.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
