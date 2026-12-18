import 'package:flutter/material.dart';

import '../models/detection.dart';
import '../models/history_item.dart';
import '../services/history_service.dart';
import '../theme.dart';
import '../widgets/detection_painter.dart';
import 'inspect_screen.dart';

class HistoryDetailScreen extends StatelessWidget {
  final HistoryItem item;
  const HistoryDetailScreen({super.key, required this.item});

  void _inspect(BuildContext context, Detection d) {
    openInspect(
      context,
      imagePath: item.imagePath,
      imageWidth: item.imageWidth,
      imageHeight: item.imageHeight,
      detections: item.detections,
      initial: d,
    );
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus hasil ini?'),
        content:
            const Text('Gambar dan data deteksi akan dihapus dari perangkat.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    await HistoryService.instance.delete(item.id);
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Riwayat'),
        actions: [
          IconButton(
            tooltip: 'Hapus',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          children: [
            Text(item.dateLabel,
                style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 10),
            AnnotatedImage(
              path: item.imagePath,
              imageWidth: item.imageWidth,
              imageHeight: item.imageHeight,
              detections: item.detections,
              onTapDetection: (d) => _inspect(context, d),
            ),
            if (item.detections.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(Icons.touch_app_outlined,
                      size: 14, color: AppColors.teal),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Ketuk kotak atau daftar deteksi untuk Inspect',
                      style: TextStyle(color: AppColors.teal, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            DetectionSummary(
              detections: item.detections,
              threshold: item.threshold,
              onInspect: (d) => _inspect(context, d),
            ),
            const SizedBox(height: 12),
            const Text(kConfidenceNote,
                style: TextStyle(color: AppColors.muted, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}