import 'package:flutter/material.dart';

import '../models/detection.dart';
import '../services/history_service.dart';
import '../services/settings_service.dart';
import '../services/tflite_service.dart';
import '../theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double _thr = SettingsService.defaultThreshold;

  @override
  void initState() {
    super.initState();
    SettingsService.getThreshold().then((v) {
      if (mounted) setState(() => _thr = v);
    });
  }

  Future<void> _clearHistory() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus semua riwayat?'),
        content: const Text('Semua gambar dan data deteksi tersimpan akan dihapus.'),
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
    await HistoryService.instance.clear();
    if (mounted) showSnack(context, 'Riwayat dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    final t = TfliteService.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Ambang confidence',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      Text('${(_thr * 100).round()}%',
                          style: const TextStyle(
                              color: AppColors.teal, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  Slider(
                    value: _thr.clamp(0.05, 0.95),
                    min: 0.05,
                    max: 0.95,
                    divisions: 18,
                    label: '${(_thr * 100).round()}%',
                    onChanged: (v) => setState(() => _thr = v),
                    onChangeEnd: SettingsService.setThreshold,
                  ),
                  const Text(
                    'Makin rendah → makin banyak deteksi (lebih banyak false positive). '
                    'Makin tinggi → lebih ketat (bisa melewatkan cacat).',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Informasi model',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  _row('File', TfliteService.modelAsset),
                  _row('Input', '${t.inputShape} float32 (NCHW)'),
                  _row('Output', '${t.outputShape}'),
                  _row('Kelas', '${kClassNames.length}: ${kClassNames.join(', ')}'),
                  _row('NMS IoU', '${TfliteService.nmsIou}'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Informasi aplikasi',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  _row('Versi', '1.0.0 (MVP)'),
                  _row('Inferensi', 'Lokal, tanpa server'),
                  const SizedBox(height: 8),
                  const Text(kConfidenceNote,
                      style: TextStyle(color: AppColors.muted, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger),
              ),
              onPressed: _clearHistory,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Hapus Riwayat'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
                width: 80,
                child: Text(k, style: const TextStyle(color: AppColors.muted))),
            Expanded(child: Text(v)),
          ],
        ),
      );
}