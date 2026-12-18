import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class ImageValidationException implements Exception {
  final String message;
  ImageValidationException(this.message);
  @override
  String toString() => message;
}

class PreprocessResult {
  /// Tensor NCHW flat: [3 * size * size], RGB, 0..1
  final Float32List data;
  final int origWidth, origHeight;
  final double scaleX, scaleY, padX, padY;

  const PreprocessResult({
    required this.data,
    required this.origWidth,
    required this.origHeight,
    required this.scaleX,
    required this.scaleY,
    required this.padX,
    required this.padY,
  });
}

class _PrepArgs {
  final Uint8List bytes;
  final int size;
  final bool letterbox;
  const _PrepArgs(this.bytes, this.size, this.letterbox);
}

class ImageProcessingService {
  static const int inputSize = 320;

  /// FALSE = resize langsung ke 320x320, SAMA dengan script Python referensi.
  /// Ubah ke true hanya kalau model dilatih/dievaluasi dengan letterbox.
  static const bool useLetterbox = false;

  static const int maxFileBytes = 40 * 1024 * 1024;

  static bool _isJpeg(Uint8List b) =>
      b.length > 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF;

  static bool _isPng(Uint8List b) =>
      b.length > 8 &&
      b[0] == 0x89 &&
      b[1] == 0x50 &&
      b[2] == 0x4E &&
      b[3] == 0x47;

  static Future<Uint8List> readAndValidate(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw ImageValidationException('File gambar tidak ditemukan.');
    }
    final len = await file.length();
    if (len == 0) {
      throw ImageValidationException('File gambar kosong.');
    }
    if (len > maxFileBytes) {
      throw ImageValidationException(
          'Gambar terlalu besar (maks ${maxFileBytes ~/ (1024 * 1024)} MB).');
    }
    final bytes = await file.readAsBytes();
    if (!_isJpeg(bytes) && !_isPng(bytes)) {
      throw ImageValidationException(
          'Format tidak didukung. Gunakan gambar JPEG atau PNG.');
    }
    return bytes;
  }

  static Future<PreprocessResult> preprocess(Uint8List bytes) async {
    final result =
        await compute(_preprocess, _PrepArgs(bytes, inputSize, useLetterbox));
    if (result == null) {
      throw ImageValidationException(
          'Gambar gagal dibaca. File mungkin rusak.');
    }
    return result;
  }
}

PreprocessResult? _preprocess(_PrepArgs a) {
  try {
    var decoded = img.decodeImage(a.bytes);
    if (decoded == null) return null;
    decoded = img.bakeOrientation(decoded);

    final w = decoded.width, h = decoded.height;
    final size = a.size;

    int newW, newH, left = 0, top = 0;
    double scaleX, scaleY;
    if (a.letterbox) {
      final s = min(size / w, size / h);
      newW = max(1, (w * s).round());
      newH = max(1, (h * s).round());
      left = ((size - newW) / 2).floor();
      top = ((size - newH) / 2).floor();
      scaleX = newW / w;
      scaleY = newH / h;
    } else {
      newW = size;
      newH = size;
      scaleX = size / w;
      scaleY = size / h;
    }

    // Downscale pakai averaging (area) supaya mirip PIL yang antialiased.
    // Linear tanpa antialias bikin foto besar jadi bergerigi -> akurasi turun.
    final isDownscale = w > newW || h > newH;
    final resized = img.copyResize(
      decoded,
      width: newW,
      height: newH,
      interpolation:
          isDownscale ? img.Interpolation.average : img.Interpolation.cubic,
    );

    final plane = size * size;
    final out = Float32List(3 * plane);
    if (a.letterbox) out.fillRange(0, out.length, 114 / 255.0);

    for (var y = 0; y < newH; y++) {
      for (var x = 0; x < newW; x++) {
        final p = resized.getPixel(x, y);
        final idx = (top + y) * size + (left + x);
        out[idx] = p.r / 255.0;
        out[plane + idx] = p.g / 255.0;
        out[2 * plane + idx] = p.b / 255.0;
      }
    }

    return PreprocessResult(
      data: out,
      origWidth: w,
      origHeight: h,
      scaleX: scaleX,
      scaleY: scaleY,
      padX: left.toDouble(),
      padY: top.toDouble(),
    );
  } catch (_) {
    return null;
  }
}