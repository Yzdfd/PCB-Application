import 'dart:ui';

const List<String> kClassNames = [
  'mouse_bite',
  'spur',
  'missing_hole',
  'short',
  'open_circuit',
  'spurious_copper',
];

const List<String> kClassDesc = [
  'Kerusakan kecil pada tepi PCB.',
  'Tonjolan tembaga yang tidak diinginkan.',
  'Lubang yang seharusnya ada tidak ditemukan.',
  'Jalur/area konduktif yang menyebabkan hubungan tidak diinginkan.',
  'Jalur konduktif terputus.',
  'Tembaga berlebih yang tidak seharusnya ada.',
];

const String kConfidenceNote =
    'Confidence adalah skor model, bukan jaminan kepastian cacat. '
    'Hasil ini alat bantu inspeksi, bukan pengganti keputusan akhir quality control.';

class Detection {
  final int classId;
  final double confidence;
  // Koordinat dalam piksel gambar asli.
  final double left, top, right, bottom;

  const Detection({
    required this.classId,
    required this.confidence,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  String get label => kClassNames[classId];
  double get area => (right - left) * (bottom - top);
  Rect get rect => Rect.fromLTRB(left, top, right, bottom);

  Map<String, dynamic> toJson() => {
        'classId': classId,
        'confidence': confidence,
        'left': left,
        'top': top,
        'right': right,
        'bottom': bottom,
      };

  factory Detection.fromJson(Map<String, dynamic> j) => Detection(
        classId: (j['classId'] as num).toInt(),
        confidence: (j['confidence'] as num).toDouble(),
        left: (j['left'] as num).toDouble(),
        top: (j['top'] as num).toDouble(),
        right: (j['right'] as num).toDouble(),
        bottom: (j['bottom'] as num).toDouble(),
      );
}