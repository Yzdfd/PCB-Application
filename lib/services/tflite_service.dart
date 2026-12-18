import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/detection.dart';
import 'image_processing_service.dart';

class ModelException implements Exception {
  final String message;
  ModelException(this.message);
  @override
  String toString() => message;
}

class DetectionResult {
  final List<Detection> detections;
  final int imageWidth, imageHeight;
  final int preprocessMs, inferenceMs, postprocessMs;

  const DetectionResult({
    required this.detections,
    required this.imageWidth,
    required this.imageHeight,
    required this.preprocessMs,
    required this.inferenceMs,
    required this.postprocessMs,
  });
}

typedef StageCallback = void Function(String stage);

class TfliteService {
  TfliteService._();
  static final TfliteService instance = TfliteService._();

  static const String modelAsset = 'assets/models/best.tflite';
  static const int inputSize = ImageProcessingService.inputSize; // 320
  static const int numClasses = 6;
  static const int numAnchors = 2100;
  static const int numChannels = 4 + numClasses; // 10
  static const double nmsIou = 0.45;
  static const int maxDetections = 100;

  /// Sama seperti Python: box (cx,cy,w,h) dinormalisasi 0..1 lalu dikali 320.
  static const bool boxesAreNormalized = true;

  Interpreter? _interpreter;
  IsolateInterpreter? _isolate;
  bool _busy = false;
  List<int> inputShape = const [];
  List<int> outputShape = const [];

  bool get isLoaded => _interpreter != null;
  bool get isBusy => _busy;

  Future<void> load() async {
    if (_interpreter != null) return;

    try {
      await rootBundle.load(modelAsset);
    } catch (_) {
      throw ModelException('File model tidak ditemukan di $modelAsset.');
    }

    try {
      final options = InterpreterOptions()..threads = 4;
      final interp = await Interpreter.fromAsset(modelAsset, options: options);

      final inT = interp.getInputTensor(0);
      final outT = interp.getOutputTensor(0);

      if (!listEquals(inT.shape, [1, 3, inputSize, inputSize])) {
        interp.close();
        throw ModelException(
            'Bentuk input model tidak sesuai: ${inT.shape} (harus [1, 3, $inputSize, $inputSize]).');
      }
      if (!listEquals(outT.shape, [1, numChannels, numAnchors])) {
        interp.close();
        throw ModelException(
            'Bentuk output model tidak sesuai: ${outT.shape} (harus [1, $numChannels, $numAnchors]).');
      }
      if (!inT.type.toString().toLowerCase().contains('float32')) {
        interp.close();
        throw ModelException('Tipe input model harus float32.');
      }

      inputShape = List<int>.from(inT.shape);
      outputShape = List<int>.from(outT.shape);
      _interpreter = interp;

      // Inferensi di isolate terpisah supaya animasi loading tidak freeze.
      // Kalau ada error compile di baris ini, hapus baris ini dan ganti
      // `await _isolate!.run(...)` di detect() dengan `interp.run(...)`.
      _isolate = await IsolateInterpreter.create(address: interp.address);
    } on ModelException {
      rethrow;
    } catch (e) {
      throw ModelException('Model gagal dimuat: $e');
    }
  }

  Future<DetectionResult> detect(
    String imagePath, {
    required double confThreshold,
    StageCallback? onStage,
  }) async {
    final interp = _interpreter;
    if (interp == null) throw ModelException('Model belum dimuat.');
    if (_busy) throw ModelException('Proses deteksi masih berjalan.');
    _busy = true;

    try {
      final sw = Stopwatch()..start();

      onStage?.call('Membaca gambar…');
      final bytes = await ImageProcessingService.readAndValidate(imagePath);

      onStage?.call('Menyiapkan gambar…');
      final prep = await ImageProcessingService.preprocess(bytes);
      final tPre = sw.elapsedMilliseconds;

      onStage?.call('Menjalankan model…');
      sw
        ..reset()
        ..start();
      final input = _toNested(prep.data);
      final output = List.generate(
        1,
        (_) => List.generate(
            numChannels, (_) => List<double>.filled(numAnchors, 0.0)),
      );
      final iso = _isolate;
      if (iso != null) {
        await iso.run(input, output);
      } else {
        interp.run(input, output);
      }
      final tInf = sw.elapsedMilliseconds;

      onStage?.call('Menganalisis cacat…');
      sw
        ..reset()
        ..start();
      final dets = _postprocess(output[0], prep, confThreshold);
      final tPost = sw.elapsedMilliseconds;

      _debugParity(prep, dets);

      return DetectionResult(
        detections: dets,
        imageWidth: prep.origWidth,
        imageHeight: prep.origHeight,
        preprocessMs: tPre,
        inferenceMs: tInf,
        postprocessMs: tPost,
      );
    } on ImageValidationException {
      rethrow;
    } on ModelException {
      rethrow;
    } catch (e) {
      throw ModelException('Gagal menjalankan model: $e');
    } finally {
      _busy = false;
    }
  }

  List<List<List<List<double>>>> _toNested(Float32List d) {
    const s = inputSize;
    const plane = s * s;
    return [
      List.generate(
        3,
        (c) => List.generate(
          s,
          (y) => List.generate(s, (x) => d[c * plane + y * s + x]),
        ),
      ),
    ];
  }

  /// out: [10][2100]. Baris 0..3 = cx,cy,w,h ; baris 4..9 = skor 6 kelas.
  /// Logikanya disamakan 1:1 dengan script Python.
  List<Detection> _postprocess(
    List<List<double>> out,
    PreprocessResult p,
    double thr,
  ) {
    final coordScale = boxesAreNormalized ? inputSize.toDouble() : 1.0;

    final cands = <Detection>[];
    for (var i = 0; i < numAnchors; i++) {
      var best = -1;
      var bestScore = -1.0;
      for (var c = 0; c < numClasses; c++) {
        final s = out[4 + c][i]; // skor mentah, tanpa sigmoid
        if (s > bestScore) {
          bestScore = s;
          best = c;
        }
      }
      if (best < 0 || bestScore < thr) continue;

      final cx = out[0][i] * coordScale;
      final cy = out[1][i] * coordScale;
      final w = out[2][i] * coordScale;
      final h = out[3][i] * coordScale;

      var x1 = ((cx - w / 2) - p.padX) / p.scaleX;
      var y1 = ((cy - h / 2) - p.padY) / p.scaleY;
      var x2 = ((cx + w / 2) - p.padX) / p.scaleX;
      var y2 = ((cy + h / 2) - p.padY) / p.scaleY;

      x1 = x1.clamp(0.0, p.origWidth.toDouble());
      x2 = x2.clamp(0.0, p.origWidth.toDouble());
      y1 = y1.clamp(0.0, p.origHeight.toDouble());
      y2 = y2.clamp(0.0, p.origHeight.toDouble());
      if (x2 - x1 < 1 || y2 - y1 < 1) continue;

      cands.add(Detection(
        classId: best,
        confidence: bestScore,
        left: x1,
        top: y1,
        right: x2,
        bottom: y2,
      ));
    }

    // Class-aware NMS.
    cands.sort((a, b) => b.confidence.compareTo(a.confidence));
    final kept = <Detection>[];
    for (final d in cands) {
      var keep = true;
      for (final k in kept) {
        if (k.classId == d.classId && _iou(k, d) > nmsIou) {
          keep = false;
          break;
        }
      }
      if (keep) {
        kept.add(d);
        if (kept.length >= maxDetections) break;
      }
    }
    return kept;
  }

  double _iou(Detection a, Detection b) {
    final l = max(a.left, b.left);
    final t = max(a.top, b.top);
    final r = min(a.right, b.right);
    final bt = min(a.bottom, b.bottom);
    final inter = max(0.0, r - l) * max(0.0, bt - t);
    final union = a.area + b.area - inter;
    return union <= 0 ? 0.0 : inter / union;
  }

  /// Bandingkan log ini dengan Python:
  ///   print(input_data[0,0,0,:5], input_data.mean())
  /// Angkanya harus mirip (gak harus identik karena beda library resize).
  void _debugParity(PreprocessResult prep, List<Detection> dets) {
    if (!kDebugMode) return;
    final d = prep.data;
    double sum = 0;
    for (final v in d) {
      sum += v;
    }
    debugPrint('[parity] image=${prep.origWidth}x${prep.origHeight}');
    debugPrint(
        '[parity] input R[0,0,:5]=${d.sublist(0, 5).map((e) => e.toStringAsFixed(4)).toList()} mean=${(sum / d.length).toStringAsFixed(4)}');
    for (final x in dets.take(5)) {
      debugPrint(
          '[parity] ${x.label} ${x.confidence.toStringAsFixed(4)} [${x.left.round()}, ${x.top.round()}, ${x.right.round()}, ${x.bottom.round()}]');
    }
  }
}