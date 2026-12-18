import 'dart:math';

import 'package:flutter/material.dart';

import '../services/tflite_service.dart';
import '../theme.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..forward();

  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  String? _error;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    setState(() => _error = null);
    try {
      await Future.wait([
        TfliteService.instance.load(),
        Future.delayed(const Duration(milliseconds: 2800)),
      ]);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (_, __, ___) => const HomeScreen(),
          transitionsBuilder: (_, a, __, child) =>
              FadeTransition(opacity: a, child: child),
        ),
      );
    } on ModelException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat model: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.15),
                radius: 0.9,
                colors: [Color(0xFF123347), AppColors.bg],
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _intro,
            builder: (_, __) =>
                CustomPaint(painter: _TracePainter(_intro.value)),
          ),
          AnimatedBuilder(
            animation: _loop,
            builder: (_, __) =>
                CustomPaint(painter: _SweepPainter(_loop.value)),
          ),
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 5),
                _Logo(intro: _intro, loop: _loop),
                const SizedBox(height: 28),
                _Reveal(
                  intro: _intro,
                  from: 0.35,
                  to: 0.7,
                  child: const Text(
                    'PCB Defect Detector',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _Reveal(
                  intro: _intro,
                  from: 0.5,
                  to: 0.85,
                  child: const Text(
                    'Inspeksi cacat PCB • YOLO • TFLite on-device',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                ),
                const Spacer(flex: 4),
                if (_error == null)
                  Column(
                    children: [
                      SizedBox(
                        width: 180,
                        child: AnimatedBuilder(
                          animation: _intro,
                          builder: (_, __) => ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: _intro.value,
                              minHeight: 3,
                              color: AppColors.teal,
                              backgroundColor: AppColors.cardBorder,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text('Memuat model…',
                          style: TextStyle(color: AppColors.muted)),
                    ],
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      children: [
                        Text(_error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.danger)),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _boot,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Reveal extends StatelessWidget {
  final Animation<double> intro;
  final double from, to;
  final Widget child;
  const _Reveal({
    required this.intro,
    required this.from,
    required this.to,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: intro,
      builder: (_, __) {
        final t = Interval(from, to, curve: Curves.easeOutCubic)
            .transform(intro.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, (1 - t) * 16), child: child),
        );
      },
    );
  }
}

class _Logo extends StatelessWidget {
  final Animation<double> intro, loop;
  const _Logo({required this.intro, required this.loop});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([intro, loop]),
      builder: (_, __) {
        final s = const Interval(0.0, 0.45, curve: Curves.easeOutBack)
            .transform(intro.value);
        final pulse = 1 + 0.03 * sin(loop.value * 2 * pi);
        return Opacity(
          opacity: s.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: (0.6 + 0.4 * s) * pulse,
            child: SizedBox(
              width: 140,
              height: 140,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(140, 140),
                    painter: _RingPainter(loop.value * 2 * pi),
                  ),
                  Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.card,
                      border: Border.all(
                          color: AppColors.teal.withValues(alpha: 0.6),
                          width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.teal.withValues(alpha: 0.35),
                          blurRadius: 30,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.memory,
                        size: 46, color: AppColors.teal),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  final double rotation;
  _RingPainter(this.rotation);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 4;
    final rect = Rect.fromCircle(center: c, radius: r);

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.teal.withValues(alpha: 0.18),
    );

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          colors: [Colors.transparent, AppColors.teal],
          stops: const [0.0, 1.0],
          transform: GradientRotation(rotation),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.rotation != rotation;
}

class _SweepPainter extends CustomPainter {
  final double t;
  _SweepPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final y = t * size.height;
    final band = Rect.fromLTWH(0, y - 60, size.width, 120);
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            AppColors.teal.withValues(alpha: 0.10),
            Colors.transparent,
          ],
        ).createShader(band),
    );
  }

  @override
  bool shouldRepaint(covariant _SweepPainter old) => old.t != t;
}

/// Jalur PCB yang "tergambar" satu per satu, berakhir di pad.
class _TracePainter extends CustomPainter {
  final double t;
  _TracePainter(this.t);

  static const _traces = <List<Offset>>[
    [Offset(0, .14), Offset(.24, .14), Offset(.32, .22), Offset(.32, .34)],
    [Offset(1, .10), Offset(.80, .10), Offset(.70, .20), Offset(.70, .33)],
    [Offset(0, .30), Offset(.10, .30), Offset(.18, .38), Offset(.18, .46)],
    [Offset(1, .38), Offset(.90, .38), Offset(.84, .44), Offset(.84, .52)],
    [Offset(0, .74), Offset(.20, .74), Offset(.30, .64), Offset(.30, .54)],
    [Offset(1, .80), Offset(.78, .80), Offset(.68, .70), Offset(.68, .56)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.teal.withValues(alpha: 0.45);
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = AppColors.teal.withValues(alpha: 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    final padRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.mint;
    final padFill = Paint()..color = AppColors.bg;

    for (var i = 0; i < _traces.length; i++) {
      final pts = _traces[i]
          .map((f) => Offset(f.dx * size.width, f.dy * size.height))
          .toList();
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }

      final local = Curves.easeOut
          .transform(((t * 1.5) - i * 0.08).clamp(0.0, 1.0).toDouble());
      for (final m in path.computeMetrics()) {
        final sub = m.extractPath(0, m.length * local);
        canvas.drawPath(sub, glow);
        canvas.drawPath(sub, line);
      }
      if (local > 0.97) {
        canvas.drawCircle(pts.last, 6, padFill);
        canvas.drawCircle(pts.last, 6, padRing);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TracePainter old) => old.t != t;
}