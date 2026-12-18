import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';

import '../data/defect_info.dart';
import '../models/detection.dart';
import '../theme.dart';
import 'defect_info_view.dart';

const _palette = [
  Color(0xFFFF5252),
  Color(0xFFFFC107),
  Color(0xFF40C4FF),
  Color(0xFFE040FB),
  Color(0xFFFF6E40),
  Color(0xFF69F0AE),
];

Color classColor(int id) => _palette[id % _palette.length];

class DetectionPainter extends CustomPainter {
  final List<Detection> detections;
  final double imageWidth, imageHeight;

  DetectionPainter({
    required this.detections,
    required this.imageWidth,
    required this.imageHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / imageWidth;
    final sy = size.height / imageHeight;

    for (final d in detections) {
      final color = classColor(d.classId);
      final rect =
          Rect.fromLTRB(d.left * sx, d.top * sy, d.right * sx, d.bottom * sy);

      canvas.drawRect(
        rect,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: '${d.label} ${(d.confidence * 100).round()}%',
          style: const TextStyle(
            color: Colors.black,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final double boxW = tp.width + 8.0;
      final double boxH = tp.height + 2.0;
      final double dx = rect.left.clamp(0.0, max<double>(0.0, size.width - boxW));
      double dy = rect.top - boxH;
      if (dy < 0) dy = rect.top;

      canvas.drawRect(
        Rect.fromLTWH(dx, dy, boxW, boxH),
        Paint()..color = color,
      );
      tp.paint(canvas, Offset(dx + 4, dy + 1));
    }
  }

  @override
  bool shouldRepaint(covariant DetectionPainter old) =>
      old.detections != detections ||
      old.imageWidth != imageWidth ||
      old.imageHeight != imageHeight;
}

class AnnotatedImage extends StatelessWidget {
  final String path;
  final int imageWidth, imageHeight;
  final List<Detection> detections;

  /// Dipanggil saat user mengetuk sebuah kotak deteksi (untuk Inspect).
  final ValueChanged<Detection>? onTapDetection;

  const AnnotatedImage({
    super.key,
    required this.path,
    required this.imageWidth,
    required this.imageHeight,
    required this.detections,
    this.onTapDetection,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: imageWidth / imageHeight,
        child: LayoutBuilder(
          builder: (context, c) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: onTapDetection == null
                  ? null
                  : (t) {
                      final x = t.localPosition.dx / c.maxWidth * imageWidth;
                      final y = t.localPosition.dy / c.maxHeight * imageHeight;
                      // toleransi 12 px layar supaya kotak kecil gampang diketuk
                      final tol = 12 / (c.maxWidth / imageWidth);
                      Detection? hit;
                      for (final d in detections) {
                        if (d.rect.inflate(tol).contains(Offset(x, y)) &&
                            (hit == null || d.area < hit.area)) {
                          hit = d;
                        }
                      }
                      if (hit != null) onTapDetection!(hit);
                    },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(path),
                    fit: BoxFit.fill,
                    cacheWidth: 1600,
                    errorBuilder: (_, __, ___) => const _MissingImage(),
                  ),
                  CustomPaint(
                    painter: DetectionPainter(
                      detections: detections,
                      imageWidth: imageWidth.toDouble(),
                      imageHeight: imageHeight.toDouble(),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MissingImage extends StatelessWidget {
  const _MissingImage();
  @override
  Widget build(BuildContext context) => Container(
        color: AppColors.card,
        alignment: Alignment.center,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.broken_image_outlined, color: AppColors.muted, size: 40),
            SizedBox(height: 8),
            Text('Gambar tidak tersedia',
                style: TextStyle(color: AppColors.muted)),
          ],
        ),
      );
}

/// Ringkasan: jumlah deteksi, chip per kelas, daftar deteksi (bisa di-Inspect),
/// lalu penjelasan + saran perbaikan per jenis cacat yang terdeteksi.
class DetectionSummary extends StatelessWidget {
  final List<Detection> detections;
  final double threshold;
  final ValueChanged<Detection>? onInspect;

  const DetectionSummary({
    super.key,
    required this.detections,
    required this.threshold,
    this.onInspect,
  });

  @override
  Widget build(BuildContext context) {
    final thrText = '${(threshold * 100).round()}%';
    final sorted = [...detections]
      ..sort((a, b) => b.confidence.compareTo(a.confidence));

    final counts = <int, int>{};
    for (final d in detections) {
      counts[d.classId] = (counts[d.classId] ?? 0) + 1;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Panel(
          child: Row(
            children: [
              Text(
                '${detections.length}',
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: AppColors.teal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Deteksi',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                    Text('Ambang confidence $thrText',
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (detections.isEmpty)
          Panel(
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline,
                    color: AppColors.mint, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Tidak ada deteksi dengan confidence ≥ $thrText. '
                    'Ini bukan error — coba turunkan ambang di Pengaturan bila perlu.',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ),
              ],
            ),
          )
        else ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: counts.entries.map((e) {
              final c = classColor(e.key);
              return Chip(
                backgroundColor: c.withValues(alpha: 0.15),
                side: BorderSide(color: c),
                label: Text('${kClassNames[e.key]} × ${e.value}'),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          ...sorted.map((d) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _DetectionTile(
                  d: d,
                  onTap: onInspect == null ? null : () => onInspect!(d),
                ),
              )),
          const SizedBox(height: 12),
          const Text('Penjelasan & saran perbaikan',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          ...counts.keys.map((id) {
            final info = kDefectInfo[id];
            final c = classColor(id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                padding: EdgeInsets.zero,
                child: Theme(
                  data: Theme.of(context)
                      .copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    leading: Container(
                      width: 12,
                      height: 12,
                      decoration:
                          BoxDecoration(color: c, shape: BoxShape.circle),
                    ),
                    title: Text(info.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(info.subtitle,
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12)),
                    children: [DefectInfoBody(info: info)],
                  ),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _DetectionTile extends StatelessWidget {
  final Detection d;
  final VoidCallback? onTap;
  const _DetectionTile({required this.d, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = classColor(d.classId);
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.label,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(kClassDesc[d.classId],
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${(d.confidence * 100).toStringAsFixed(1)}%',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, color: AppColors.teal)),
              const Text('Confidence',
                  style: TextStyle(color: AppColors.muted, fontSize: 10)),
            ],
          ),
          if (onTap != null) ...[
            const SizedBox(width: 8),
            const Icon(Icons.zoom_in, color: AppColors.teal),
          ],
        ],
      ),
    );
  }
}