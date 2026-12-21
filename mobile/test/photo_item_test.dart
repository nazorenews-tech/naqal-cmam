import 'package:flutter_test/flutter_test.dart';
import 'package:aura_ai_camera/models/photo_item.dart';

void main() {
  test('PhotoItem preserves originalPath after adding derived versions', () {
    final original = PhotoItem(
      id: '100',
      originalPath: '/docs/orig_100.jpg',
      createdAt: DateTime(2026, 12, 21),
    );

    expect(original.latestPath, '/docs/orig_100.jpg');

    final enhanced = original.copyWithVersion(
      PhotoVersion(
        path: '/docs/enh_100.jpg',
        label: 'Smart Enhance',
        engine: 'local_computational',
        createdAt: DateTime(2026, 12, 21, 12, 5),
      ),
    );

    expect(enhanced.originalPath, '/docs/orig_100.jpg');
    expect(enhanced.latestPath, '/docs/enh_100.jpg');
    expect(enhanced.versions.length, 1);
  });
}
