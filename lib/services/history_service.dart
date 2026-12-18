import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/detection.dart';
import '../models/history_item.dart';

class HistoryService {
  HistoryService._();
  static final HistoryService instance = HistoryService._();

  Directory? _dir;

  Future<Directory> _root() async {
    if (_dir != null) return _dir!;
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/history');
    if (!await d.exists()) await d.create(recursive: true);
    return _dir = d;
  }

  Future<File> _indexFile() async => File('${(await _root()).path}/index.json');

  Future<List<HistoryItem>> load() async {
    try {
      final f = await _indexFile();
      if (!await f.exists()) return [];
      final raw = await f.readAsString();
      if (raw.trim().isEmpty) return [];
      final list = (jsonDecode(raw) as List)
          .map((e) => HistoryItem.fromJson(e as Map<String, dynamic>))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    } catch (_) {
      return []; // index rusak -> anggap kosong, jangan crash
    }
  }

  Future<void> _write(List<HistoryItem> items) async {
    final f = await _indexFile();
    await f.writeAsString(jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  /// Menyalin gambar sumber ke penyimpanan app agar riwayat tetap utuh
  /// walau file asli dipindah/dihapus.
  Future<HistoryItem> save({
    required String sourcePath,
    required int imageWidth,
    required int imageHeight,
    required double threshold,
    required List<Detection> detections,
  }) async {
    final root = await _root();
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final ext = sourcePath.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
    final dest = '${root.path}/$id.$ext';
    await File(sourcePath).copy(dest);

    final item = HistoryItem(
      id: id,
      imagePath: dest,
      createdAt: DateTime.now(),
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      threshold: threshold,
      detections: detections,
    );
    final items = await load();
    items.insert(0, item);
    await _write(items);
    return item;
  }

  Future<void> delete(String id) async {
    final items = await load();
    final target = items.where((e) => e.id == id).toList();
    for (final t in target) {
      final f = File(t.imagePath);
      if (await f.exists()) await f.delete();
    }
    items.removeWhere((e) => e.id == id);
    await _write(items);
  }

  Future<void> clear() async {
    final items = await load();
    for (final t in items) {
      final f = File(t.imagePath);
      if (await f.exists()) await f.delete();
    }
    await _write([]);
  }
}