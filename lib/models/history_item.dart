import 'detection.dart';

class HistoryItem {
  final String id;
  final String imagePath;
  final DateTime createdAt;
  final int imageWidth;
  final int imageHeight;
  final double threshold;
  final List<Detection> detections;

  const HistoryItem({
    required this.id,
    required this.imagePath,
    required this.createdAt,
    required this.imageWidth,
    required this.imageHeight,
    required this.threshold,
    required this.detections,
  });

  String get dateLabel {
    String p(int n) => n.toString().padLeft(2, '0');
    final d = createdAt;
    return '${p(d.day)}/${p(d.month)}/${d.year} ${p(d.hour)}:${p(d.minute)}';
  }

  /// Kelas dengan jumlah deteksi terbanyak.
  String? get topClass {
    if (detections.isEmpty) return null;
    final c = <int, int>{};
    for (final d in detections) {
      c[d.classId] = (c[d.classId] ?? 0) + 1;
    }
    final best = c.entries.reduce((a, b) => b.value > a.value ? b : a);
    return kClassNames[best.key];
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'imagePath': imagePath,
        'createdAt': createdAt.toIso8601String(),
        'imageWidth': imageWidth,
        'imageHeight': imageHeight,
        'threshold': threshold,
        'detections': detections.map((e) => e.toJson()).toList(),
      };

  factory HistoryItem.fromJson(Map<String, dynamic> j) => HistoryItem(
        id: j['id'] as String,
        imagePath: j['imagePath'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        imageWidth: (j['imageWidth'] as num).toInt(),
        imageHeight: (j['imageHeight'] as num).toInt(),
        threshold: (j['threshold'] as num).toDouble(),
        detections: (j['detections'] as List)
            .map((e) => Detection.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}