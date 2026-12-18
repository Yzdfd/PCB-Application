import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/detection.dart';
import '../services/image_processing_service.dart';
import '../services/settings_service.dart';
import '../services/tflite_service.dart';
import '../theme.dart';
import '../widgets/detection_painter.dart';
import '../widgets/scan_loading.dart';
import 'defect_guide_screen.dart';
import 'history_screen.dart';
import 'result_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _picker = ImagePicker();
  final _stage = ValueNotifier<String>('Menyiapkan…');
  bool _busy = false;
  String? _previewPath;

  @override
  void dispose() {
    _stage.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final XFile? file = await _picker.pickImage(source: source);
      if (file == null) return;

      _stage.value = 'Menyiapkan…';
      setState(() => _previewPath = file.path);

      final thr = await SettingsService.getThreshold();

      // Minimal 700 ms supaya animasi scan terbaca, tidak sekadar berkedip.
      final res = await Future.wait<Object?>([
        TfliteService.instance.detect(
          file.path,
          confThreshold: thr,
          onStage: (s) => _stage.value = s,
        ),
        Future<void>.delayed(const Duration(milliseconds: 700)),
      ]);
      final result = res[0] as DetectionResult;

      if (!mounted) return;
      setState(() => _previewPath = null);
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            imagePath: file.path,
            result: result,
            threshold: thr,
          ),
        ),
      );
    } on ImageValidationException catch (e) {
      if (mounted) showSnack(context, e.message);
    } on ModelException catch (e) {
      if (mounted) showSnack(context, e.message);
    } on PlatformException {
      if (mounted) {
        showSnack(context,
            'Tidak bisa membuka kamera/galeri. Periksa izin aplikasi.');
      }
    } catch (e) {
      if (mounted) showSnack(context, 'Terjadi kesalahan: $e');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _previewPath = null;
        });
      }
    }
  }

  // ===== BENCHMARK SEMENTARA (hapus setelah ambil data) =====
  String _stat(List<double> v) {
    final avg = v.reduce((a, b) => a + b) / v.length;
    return '${avg.toStringAsFixed(1)} ms '
        '(min ${v.reduce(min).toStringAsFixed(1)}, '
        'max ${v.reduce(max).toStringAsFixed(1)})';
  }

  Future<void> _benchmark() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final XFile? file = await _picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final thr = await SettingsService.getThreshold();

      const runs = 30;
      final totals = <double>[];
      final perStage = <String, List<double>>{};

      for (var i = 0; i < runs + 1; i++) {
        final sw = Stopwatch()..start();
        final stages = <String, double>{};
        String cur = 'Mulai';
        var last = 0;

        void closeStage() {
          final now = sw.elapsedMicroseconds;
          stages[cur] = (stages[cur] ?? 0) + (now - last) / 1000;
          last = now;
        }

        await TfliteService.instance.detect(
          file.path,
          confThreshold: thr,
          onStage: (s) {
            closeStage();
            cur = s;
          },
        );
        closeStage();
        sw.stop();

        if (i == 0) continue; // run pertama = warm-up, dibuang
        totals.add(sw.elapsedMicroseconds / 1000);
        stages.forEach(
            (k, v) => perStage.putIfAbsent(k, () => <double>[]).add(v));
      }

      final avgTotal = totals.reduce((a, b) => a + b) / totals.length;
      final buf = StringBuffer('Jumlah run: $runs (warm-up dibuang)\n\n');
      perStage.forEach((k, v) => buf.writeln('$k: ${_stat(v)}'));
      buf.writeln('\nTOTAL: ${_stat(totals)}');
      buf.writeln('FPS: ${(1000 / avgTotal).toStringAsFixed(1)}');

      final report = buf.toString();
      debugPrint('===== BENCHMARK =====\n$report');

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Hasil Benchmark'),
          content: SingleChildScrollView(child: SelectableText(report)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) showSnack(context, 'Benchmark gagal: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  // ===== AKHIR BENCHMARK =====

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PCB Defect Detector'),
        actions: [
          IconButton(
            tooltip: 'Riwayat',
            icon: const Icon(Icons.history),
            onPressed: _busy ? null : () => _open(const HistoryScreen()),
          ),
          IconButton(
            tooltip: 'Pengaturan',
            icon: const Icon(Icons.settings_outlined),
            onPressed: _busy ? null : () => _open(const SettingsScreen()),
          ),
        ],
      ),
      body: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Panel(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.memory, size: 40, color: AppColors.teal),
                      const SizedBox(height: 12),
                      const Text('Inspeksi cacat PCB',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      const Text(
                        'Deteksi dijalankan langsung di perangkat. '
                        'Tanpa internet, gambar tidak dikirim ke server.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed:
                            _busy ? null : () => _pick(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Pilih Gambar'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed:
                            _busy ? null : () => _pick(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('Ambil Foto'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Panel(
                  onTap: () => _open(const DefectGuideScreen()),
                  child: const Row(
                    children: [
                      Icon(Icons.menu_book_outlined,
                          color: AppColors.mint, size: 30),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Panduan Cacat PCB',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                            Text(
                              'Penyebab, dampak, dan saran perbaikan 6 jenis cacat',
                              style: TextStyle(
                                  color: AppColors.muted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right, color: AppColors.muted),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Jenis cacat yang dikenali',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(kClassNames.length, (i) {
                    final c = classColor(i);
                    return ActionChip(
                      backgroundColor: c.withValues(alpha: 0.15),
                      side: BorderSide(color: c),
                      label: Text(kClassNames[i]),
                      onPressed: () =>
                          _open(DefectGuideScreen(initialClassId: i)),
                    );
                  }),
                ),
                const SizedBox(height: 20),
                const Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.tips_and_updates_outlined,
                            color: AppColors.teal, size: 20),
                        SizedBox(width: 8),
                        Text('Tips foto biar hasil akurat',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ]),
                      SizedBox(height: 8),
                      Text(
                        '• Pencahayaan merata, hindari bayangan dan pantulan.\n'
                        '• Ambil tegak lurus di atas PCB, jangan miring.\n'
                        '• Pastikan fokus tajam dan PCB memenuhi frame.\n'
                        '• Gunakan latar polos dan kontras dengan PCB.',
                        style: TextStyle(
                            color: AppColors.muted, fontSize: 13, height: 1.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Tombol benchmark: tampil di debug/profile, hilang di release.
                if (!kReleaseMode) ...[
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _benchmark,
                    icon: const Icon(Icons.speed),
                    label: const Text('Benchmark (30 run)'),
                  ),
                  const SizedBox(height: 16),
                ],
                const Text(kConfidenceNote,
                    style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
          if (_previewPath != null)
            ScanLoadingOverlay(imagePath: _previewPath!, stage: _stage),
        ],
      ),
    );
  }
}