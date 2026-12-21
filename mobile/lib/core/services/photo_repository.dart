import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/photo_item.dart';

class PhotoRepository extends ChangeNotifier {
  static const _storageKey = 'aura_photo_library_v1';
  List<PhotoItem> _items = [];
  List<PhotoItem> get items => List.unmodifiable(_items);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;
    final list = jsonDecode(raw) as List<dynamic>;
    _items = list
        .map((e) => PhotoItem.fromJson(e as Map<String, dynamic>))
        .toList();
    notifyListeners();
  }

  Future<PhotoItem> saveCapturedOriginal(String sourcePath) async {
    final dir = await getApplicationDocumentsDirectory();
    final auraDir = Directory('${dir.path}/aura_originals');
    if (!await auraDir.exists()) {
      await auraDir.create(recursive: true);
    }
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final targetPath = '${auraDir.path}/orig_$id.jpg';
    await File(sourcePath).copy(targetPath);

    final item = PhotoItem(
      id: id,
      originalPath: targetPath,
      createdAt: DateTime.now(),
    );
    _items.insert(0, item);
    await _persist();
    notifyListeners();
    return item;
  }

  Future<PhotoVersion> saveDerivedBytes({
    required PhotoItem parent,
    required Uint8List bytes,
    required String label,
    required String engine,
    String ext = 'jpg',
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final versionsDir = Directory('${dir.path}/aura_versions');
    if (!await versionsDir.exists()) {
      await versionsDir.create(recursive: true);
    }
    final path =
        '${versionsDir.path}/${parent.id}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await File(path).writeAsBytes(bytes);

    final version = PhotoVersion(
      path: path,
      label: label,
      engine: engine,
      createdAt: DateTime.now(),
    );
    final idx = _items.indexWhere((e) => e.id == parent.id);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWithVersion(version);
      await _persist();
      notifyListeners();
    }
    return version;
  }

  Future<void> toggleFavorite(String id) async {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    _items[idx] = _items[idx].toggleFavorite();
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_items.map((e) => e.toJson()).toList()),
    );
  }
}
