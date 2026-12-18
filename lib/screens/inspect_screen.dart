import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/defect_info.dart';
import '../models/detection.dart';
import '../theme.dart';
import '../widgets/defect_info_view.dart';
import '../widgets/detection_painter.dart';

Future<void> openInspect(
  BuildContext context, {
  required String imagePath,
  required int imageWidth,
  required int imageHeight,
  required List<Detection> detections,
  required Detection initial,
}) {
  return Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => InspectScreen(
        imagePath: imagePath,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
        detections: detections,
        initial: initial,
      ),
    ),
  );
}

class InspectScreen extends StatefulWidget {
  final String imagePath;
  final int imageWidth, imageHeight;
  final List<Detection> detections;
  final Detection initial;

  const InspectScreen({
    super.key,
    required this.imagePath,
    required this.imageWidth,
    required this.imageHeight,
    required this.detections,
    required this.initial,
  });

  @override
  State<InspectScreen> createState() => _InspectScreenState();
}

class _InspectScreenState extends State<InspectScreen> {
  late final List<Detection> _dets;
  late int _index;
  ui.Image? _image;
  bool _failed = false;
  bool _showBox = true;

  @override
  void initState() {
    super.initState();
    _dets = [...widget.detections]
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
    _index = max(0, _dets.indexOf(widget.initial));
    _loadImage();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Future<void> _loadImage() async {
    try {
      final bytes = await File(widget.imagePath).readAsBytes();
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: widget.imageWidth > 3000 ? 3000 : null,
      );
      final frame = await codec.getNextFrame();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() => _image = frame.image);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  /// Area crop di sekitar deteksi, dengan konteks secukupnya.
  Rect _cropRect(Detection d) {
    final w = d.right - d.left, h = d.bottom - d.top;
    final pad = max(max(w, h) * 0.8, 40.0);
    final r = Rect.fromLTRB(d.left - pad, d.top - pad, d.right + pad, d.bottom + pad);
    return r.intersect(Rect.fromLTWH(
        0, 0, widget.imageWidth.toDouble(), widget.imageHeight.toDouble()));
  }

  void _go(int delta) {
    setState(() => _index = (_index + delta) % _dets.length);
    if (_index < 0) _index += _dets.length;
  }

  @override
  Widget build(BuildContext context) {
    final d = _dets[_index];
    final info = kDefectInfo[d.classId];
    final c = classColor(d.classId);
    final crop = _cropRect(d);
    final viewerHeight = MediaQuery.of(context).size.height * 0.36;

    return Scaffold(
      appBar: AppBar(
        title: Text('Inspect  ${_index + 1}/${_dets.length}'),
        actions: [
          if (_dets.length > 1) ...[
            IconButton(
                tooltip: 'Sebelumnya',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _go(-1)),
            IconButton(
                tooltip: 'Berikutnya',
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _go(1)),
          ],
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(height: viewerHeight, child: _viewer(d, crop)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Cubit untuk zoom, geser untuk menggeser',
                        style: TextStyle(color: AppColors.muted, fontSize: 11)),
                  ),
                  FilterChip(
                    label: const Text('Kotak'),
                    selected: _showBox,
                    onSelected: (v) => setState(() => _showBox = v),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _dets.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final di = _dets[i];
                  return ChoiceChip(
                    selected: i == _index,
                    selectedColor: classColor(di.classId).withValues(alpha: 0.35),
                    label: Text(
                        '${i + 1}. ${di.label} ${(di.confidence * 100).round()}%'),
                    onSelected: (_) => setState(() => _index = i),
                  );
                },
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(info.name,
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w800)),
                      ),
                      Text('${(d.confidence * 100).toStringAsFixed(1)}%',
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.teal)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Lokasi x ${d.left.round()}–${d.right.round()}, y ${d.top.round()}–${d.bottom.round()}  •  '
                    'Ukuran ${(d.right - d.left).round()} × ${(d.bottom - d.top).round()} px',
                    style: const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  DefectInfoBody(info: info),
                  const SizedBox(height: 12),
                  const Text(kConfidenceNote,
                      style: TextStyle(color: AppColors.muted, fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _viewer(Detection d, Rect crop) {
    Widget child;
    if (_failed) {
      child = const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.broken_image_outlined, color: AppColors.muted, size: 40),
            SizedBox(height: 8),
            Text('Gambar tidak tersedia',
                style: TextStyle(color: AppColors.muted)),
          ],
        ),
      );
    } else if (_image == null) {
      child = const Center(child: CircularProgressIndicator());
    } else {
      child = InteractiveViewer(
        key: ValueKey(_index),
        minScale: 1,
        maxScale: 6,
        child: Center(
          child: AspectRatio(
            aspectRatio: crop.width / crop.height,
            child: CustomPaint(
              painter: _CropPainter(
                image: _image!,
                crop: crop,
                k: _image!.width / widget.imageWidth,
                det: d,
                showBox: _showBox,
              ),
            ),
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(color: Colors.black, child: child),
    );
  }
}

class _CropPainter extends CustomPainter {
  final ui.Image image;
  final Rect crop; // koordinat gambar asli
  final double k; // skala gambar asli -> gambar ter-decode
  final Detection det;
  final bool showBox;

  _CropPainter({
    required this.image,
    required this.crop,
    required this.k,
    required this.det,
    required this.showBox,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final src = Rect.fromLTRB(crop.left * k, crop.top * k, crop.right * k, crop.bottom * k);
    canvas.drawImageRect(
      image,
      src,
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.high,
    );

    if (!showBox) return;
    final sx = size.width / crop.width;
    final sy = size.height / crop.height;
    final r = Rect.fromLTRB(
      (det.left - crop.left) * sx,
      (det.top - crop.top) * sy,
      (det.right - crop.left) * sx,
      (det.bottom - crop.top) * sy,
    );
    final color = classColor(det.classId);
    canvas.drawRect(r, Paint()..color = color.withValues(alpha: 0.10));
    canvas.drawRect(
      r,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _CropPainter old) =>
      old.image != image ||
      old.crop != crop ||
      old.det != det ||
      old.showBox != showBox;
}