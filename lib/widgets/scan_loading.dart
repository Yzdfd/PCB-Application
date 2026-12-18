import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme.dart';

/// Overlay loading: foto yang dipilih di-"scan" dengan garis laser,
/// grid PCB, dan bracket sudut berdenyut. Teks status mengikuti tahap asli.
class ScanLoadingOverlay extends StatefulWidget {
  final String imagePath;
  final ValueListenable<String> stage;
  const ScanLoadingOverlay({
    super.key,
    required this.imagePath,
    required this.stage,
  });

  @override
  State<ScanLoadingOverlay> createState() => _ScanLoadingOverlayState();
}

class _ScanLoadingOverlayState extends State<ScanLoadingOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: AbsorbPointer(
        child: Container(
          color: AppColors.bg.withValues(alpha: 0.95),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 280,
                height: 280,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(
                            File(widget.imagePath),
                            fit: BoxFit.cover,
                            cacheWidth: 600,
                            color: Colors.black.withValues(alpha: 0.45),
                            colorBlendMode: BlendMode.darken,
                            errorBuilder: (_, __, ___) =>
                                Container(color: AppColors.card),
                          ),
                          CustomPaint(painter: _ScanPainter(_c)),
                        ],
                      ),
                    ),
                    CustomPaint(painter: _BracketPainter(_c)),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              ValueListenableBuilder<String>(
                valueListenable: widget.stage,
                builder: (_, s, __) => AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                              begin: const Offset(0, 0.3), end: Offset.zero)
                          .animate(anim),
                      child: child,
                    ),
                  ),
                  child: Text(
                    s,
                    key: ValueKey(s),
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.mint),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: 160,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: const LinearProgressIndicator(
                    minHeight: 4,
                    color: AppColors.teal,
                    backgroundColor: AppColors.cardBorder,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanPainter extends CustomPainter {
  final Animation<double> a;
  _ScanPainter(this.a) : super(repaint: a);

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.10)
      ..strokeWidth = 1;
    const step = 28.0;
    for (var x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final t = a.value;
    final p = t < 0.5 ? t * 2 : (1 - t) * 2;
    final y = Curves.easeInOut.transform(p) * size.height;

    final band = Rect.fromLTWH(0, y - 40, size.width, 80);
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            AppColors.teal.withValues(alpha: 0.35),
            Colors.transparent,
          ],
        ).createShader(band),
    );
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()
        ..color = AppColors.mint
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _ScanPainter old) => false;
}

class _BracketPainter extends CustomPainter {
  final Animation<double> a;
  _BracketPainter(this.a) : super(repaint: a);

  @override
  void paint(Canvas canvas, Size size) {
    final pulse = 0.65 + 0.35 * sin(a.value * 2 * pi);
    final paint = Paint()
      ..color = AppColors.teal.withValues(alpha: pulse)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const l = 30.0, i = 2.0;
    final w = size.width, h = size.height;

    canvas.drawLine(const Offset(i, i), const Offset(i + l, i), paint);
    canvas.drawLine(const Offset(i, i), const Offset(i, i + l), paint);
    canvas.drawLine(Offset(w - i, i), Offset(w - i - l, i), paint);
    canvas.drawLine(Offset(w - i, i), Offset(w - i, i + l), paint);
    canvas.drawLine(Offset(i, h - i), Offset(i + l, h - i), paint);
    canvas.drawLine(Offset(i, h - i), Offset(i, h - i - l), paint);
    canvas.drawLine(Offset(w - i, h - i), Offset(w - i - l, h - i), paint);
    canvas.drawLine(Offset(w - i, h - i), Offset(w - i, h - i - l), paint);
  }

  @override
  bool shouldRepaint(covariant _BracketPainter old) => false;
}