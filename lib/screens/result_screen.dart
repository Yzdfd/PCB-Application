import 'package:flutter/material.dart';

import '../models/detection.dart';
import '../services/history_service.dart';
import '../services/tflite_service.dart';
import '../theme.dart';
import '../widgets/detection_painter.dart';
import 'inspect_screen.dart';

class ResultScreen extends StatefulWidget {
  final String imagePath;
  final DetectionResult result;
  final double threshold;

  const ResultScreen({
    super.key,
    required this.imagePath,
    required this.result,
    required this.threshold,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _saving = false;
  bool _saved = false;

  void _inspect(Detection d) {
    final r = widget.result;
    openInspect(
      context,
      imagePath: widget.imagePath,
      imageWidth: r.imageWidth,
      imageHeight: r.imageHeight,
      detections: r.detections,
      initial: d,
    );
  }

  Future<void> _save() async {
    if (_saving || _saved) return;
    setState(() => _saving = true);
    final r = widget.result;
    try {
      await HistoryService.instance.save(
        sourcePath: widget.imagePath,
        imageWidth: r.imageWidth,
        imageHeight: r.imageHeight,
        threshold: widget.threshold,
        detections: r.detections,
      );
      if (!mounted) return;
      setState(() => _saved = true);
      showSnack(context, 'Hasil disimpan ke Riwayat.');
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal menyimpan hasil: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    return Scaffold(
      appBar: AppBar(title: const Text('Hasil Deteksi')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  AnnotatedImage(
                    path: widget.imagePath,
                    imageWidth: r.imageWidth,
                    imageHeight: r.imageHeight,
                    detections: r.detections,
                    onTapDetection: _inspect,
                  ),
                  if (r.detections.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Row(
                      children: [
                        Icon(Icons.touch_app_outlined,
                            size: 14, color: AppColors.teal),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Ketuk kotak atau daftar deteksi untuk Inspect',
                            style: TextStyle(
                                color: AppColors.teal, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  DetectionSummary(
                    detections: r.detections,
                    threshold: widget.threshold,
                    onInspect: _inspect,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Preprocess ${r.preprocessMs} ms • Inferensi ${r.inferenceMs} ms • '
                    'Post-proses ${r.postprocessMs} ms',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 11),
                  ),
                  const SizedBox(height: 8),
                  const Text(kConfidenceNote,
                      style: TextStyle(color: AppColors.muted, fontSize: 11)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.icon(
                    onPressed: (_saving || _saved) ? null : _save,
                    icon: Icon(_saved ? Icons.check : Icons.save_outlined),
                    label: Text(_saved ? 'Tersimpan' : 'Simpan Hasil'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Kembali ke Beranda'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}