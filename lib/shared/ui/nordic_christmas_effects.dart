import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/theme/theme_bloc.dart';

/// Shared Nordic Pine & Warm Candlelight holiday palette.
class NordicPalette {
  NordicPalette._();

  static const pineDeep = Color(0xFF143628);
  static const pineMid = Color(0xFF1C4A37);
  static const pineSoft = Color(0xFF286048);

  static const champagneLight = Color(0xFFF3DE9F);
  static const champagneGold = Color(0xFFD4AF37);
  static const champagneDeep = Color(0xFFB58C24);

  static const hollyBerry = Color(0xFFB93838);
  static const warmSand = Color(0xFFF2ECE0);
  static const snowIvory = Color(0xFFFAF7F0);
  static const snowTint = Color(0xFFE7F0FA);
}

/// Helper to read whether festive Christmas animations are active.
bool isFestiveEnabled(BuildContext context) {
  try {
    return context.watch<ThemeBloc>().state.festiveEffects;
  } catch (_) {
    return true;
  }
}

/// Gracefully draped warm golden fairy-light garland painted along the top
/// edge of the screen with gentle candle-like twinkling halos.
class NordicFairyLightsStrip extends StatefulWidget {
  const NordicFairyLightsStrip({super.key, this.height = 38});

  final double height;

  @override
  State<NordicFairyLightsStrip> createState() => _NordicFairyLightsStripState();
}

class _NordicFairyLightsStripState extends State<NordicFairyLightsStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = isFestiveEnabled(context);
    if (enabled && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!enabled && _controller.isAnimating) {
      _controller.stop();
    }
    if (!enabled) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _FairyLightsPainter(
              phase: _controller.value * 2 * math.pi,
              isDark: isDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _FairyLightsPainter extends CustomPainter {
  const _FairyLightsPainter({required this.phase, required this.isDark});

  final double phase;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final wireColor = isDark
        ? const Color(0xFF566B5E).withValues(alpha: 0.65)
        : const Color(0xFFC5B99E).withValues(alpha: 0.72);
    final wirePaint = Paint()
      ..color = wireColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    // Two gentle catenary swags across the top.
    final midX = size.width * 0.5;
    final path = Path()
      ..moveTo(-4, 2)
      ..quadraticBezierTo(size.width * 0.25, size.height * 0.85, midX, 5)
      ..quadraticBezierTo(
        size.width * 0.75,
        size.height * 0.85,
        size.width + 4,
        2,
      );
    canvas.drawPath(path, wirePaint);

    // Sample 9 warm golden bulbs along the two swags.
    final bulbPoints = <Offset>[];
    const perSwag = 4;
    for (var s = 0; s < 2; s++) {
      final p0 = s == 0 ? const Offset(-4, 2) : Offset(midX, 5);
      final p1 = Offset(
        size.width * (s == 0 ? 0.25 : 0.75),
        size.height * 0.85,
      );
      final p2 = s == 0 ? Offset(midX, 5) : Offset(size.width + 4, 2);
      for (var i = 1; i <= perSwag; i++) {
        final t = i / (perSwag + 1);
        final inv = 1 - t;
        final x = inv * inv * p0.dx + 2 * inv * t * p1.dx + t * t * p2.dx;
        final y = inv * inv * p0.dy + 2 * inv * t * p1.dy + t * t * p2.dy;
        bulbPoints.add(Offset(x, y));
      }
    }

    for (var i = 0; i < bulbPoints.length; i++) {
      final pt = bulbPoints[i];
      final twinkle = 0.62 + 0.38 * math.sin(phase + i * 1.15);

      // Soft warm candlelight halo
      final haloPaint = Paint()
        ..color = const Color(0xFFF6C95E).withValues(
          alpha: (isDark ? 0.34 : 0.28) * twinkle,
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
      canvas.drawCircle(Offset(pt.dx, pt.dy + 3), 7.5 * twinkle, haloPaint);

      // Little warm filament bulb
      final bulbPaint = Paint()
        ..color = Color.lerp(
          const Color(0xFFE7B64C),
          const Color(0xFFFFF7D6),
          twinkle,
        )!;
      canvas.drawCircle(Offset(pt.dx, pt.dy + 3), 2.7, bulbPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FairyLightsPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.isDark != isDark;
}

/// Ultra-lightweight, slow-drifting snow motes across the top portion of a
/// screen. Uses a single CustomPainter and IgnorePointer for silky 60fps.
class GentleSnowfallOverlay extends StatefulWidget {
  const GentleSnowfallOverlay({
    super.key,
    required this.child,
    this.height = 240,
    this.flakeCount = 18,
  });

  final Widget child;
  final double height;
  final int flakeCount;

  @override
  State<GentleSnowfallOverlay> createState() => _GentleSnowfallOverlayState();
}

class _GentleSnowfallOverlayState extends State<GentleSnowfallOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Flake> _flakes;

  @override
  void initState() {
    super.initState();
    final rand = math.Random(20261225);
    _flakes = List.generate(widget.flakeCount, (_) {
      return _Flake(
        x: rand.nextDouble(),
        yOffset: rand.nextDouble(),
        radius: 1.3 + rand.nextDouble() * 2.1,
        speed: 0.45 + rand.nextDouble() * 0.55,
        sway: 0.012 + rand.nextDouble() * 0.022,
        phase: rand.nextDouble() * 2 * math.pi,
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = isFestiveEnabled(context);
    if (enabled && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!enabled && _controller.isAnimating) {
      _controller.stop();
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Always keep the same Stack tree around widget.child so toggling festive
    // effects never unmounts or resets the underlying screen state.
    return Stack(
      children: [
        widget.child,
        if (enabled)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: widget.height,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => CustomPaint(
                  painter: _SnowPainter(
                    flakes: _flakes,
                    t: _controller.value,
                    isDark: isDark,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Flake {
  const _Flake({
    required this.x,
    required this.yOffset,
    required this.radius,
    required this.speed,
    required this.sway,
    required this.phase,
  });

  final double x;
  final double yOffset;
  final double radius;
  final double speed;
  final double sway;
  final double phase;
}

class _SnowPainter extends CustomPainter {
  const _SnowPainter({
    required this.flakes,
    required this.t,
    required this.isDark,
  });

  final List<_Flake> flakes;
  final double t;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final baseColor = isDark
        ? const Color(0xFFFFFBF0)
        : const Color(0xFFD5C8AD);
    for (final f in flakes) {
      final yNorm = (f.yOffset + t * f.speed) % 1.0;
      final fade = math.sin(yNorm * math.pi).clamp(0.0, 1.0);
      final x =
          (f.x + math.sin(t * 2 * math.pi + f.phase) * f.sway) * size.width;
      final y = yNorm * size.height;
      final paint = Paint()
        ..color = baseColor.withValues(alpha: (isDark ? 0.38 : 0.45) * fade);
      canvas.drawCircle(Offset(x, y), f.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SnowPainter oldDelegate) => oldDelegate.t != t;
}

/// Smooth Champagne Gold bezier wealth sparkline with soft candlelit area fill
/// and glowing golden endpoint dot inside the Deep Pine Hero Wealth Card.
class GoldenWealthCurve extends StatelessWidget {
  const GoldenWealthCurve({
    super.key,
    this.height = 46,
    this.points = const [0.22, 0.44, 0.36, 0.64, 0.56, 0.72, 0.94],
  });

  final double height;
  final List<double> points;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _GoldenCurvePainter(points: points)),
    );
  }
}

class _GoldenCurvePainter extends CustomPainter {
  const _GoldenCurvePainter({required this.points});

  final List<double> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final coords = <Offset>[];
    final stepX = (size.width - 10) / (points.length - 1);
    for (var i = 0; i < points.length; i++) {
      final x = 4 + i * stepX;
      final y = size.height - 6 - points[i].clamp(0.0, 1.0) * (size.height - 12);
      coords.add(Offset(x, y));
    }

    final line = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (var i = 0; i < coords.length - 1; i++) {
      final curr = coords[i];
      final next = coords[i + 1];
      final ctrlX = (curr.dx + next.dx) / 2;
      line.cubicTo(ctrlX, curr.dy, ctrlX, next.dy, next.dx, next.dy);
    }

    final area = Path.from(line)
      ..lineTo(coords.last.dx, size.height)
      ..lineTo(coords.first.dx, size.height)
      ..close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFD4AF37).withValues(alpha: 0.28),
          const Color(0xFFD4AF37).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(area, areaPaint);

    final strokePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFA8893A), Color(0xFFE7CA74), Color(0xFFFFF1C1)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(line, strokePaint);

    final tip = coords.last;
    canvas.drawCircle(
      tip,
      6.5,
      Paint()
        ..color = const Color(0xFFF6D576).withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(tip, 3.0, Paint()..color = const Color(0xFFFFF6D6));
  }

  @override
  bool shouldRepaint(covariant _GoldenCurvePainter oldDelegate) => false;
}

/// Delicate Nordic pine-branch line-art watermark tucked inside the top-right
/// corner of Deep Pine cards.
class PineBranchWatermark extends StatelessWidget {
  const PineBranchWatermark({super.key, this.size = 92});

  final double size;

  @override
  Widget build(BuildContext context) {
    if (!isFestiveEnabled(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _PineBranchPainter()),
      ),
    );
  }
}

class _PineBranchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE5C878).withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    // Main diagonal stem from top-right inward
    final stemStart = Offset(size.width * 0.96, size.height * 0.06);
    final stemEnd = Offset(size.width * 0.24, size.height * 0.62);
    canvas.drawLine(stemStart, stemEnd, paint);

    // Delicate needles radiating along both sides
    for (var i = 1; i <= 7; i++) {
      final t = i / 8.0;
      final base = Offset.lerp(stemStart, stemEnd, t)!;
      final len = 14 + (1 - (t - 0.5).abs() * 1.4) * 10;
      canvas.drawLine(base, base + Offset(-len * 0.72, -len * 0.55), paint);
      canvas.drawLine(base, base + Offset(-len * 0.15, len * 0.85), paint);
    }

    // Tiny subtle snowflake crystal nearby
    final c = Offset(size.width * 0.72, size.height * 0.68);
    const r = 6.5;
    for (var a = 0; a < 3; a++) {
      final rad = a * math.pi / 3;
      canvas.drawLine(
        c - Offset(math.cos(rad) * r, math.sin(rad) * r),
        c + Offset(math.cos(rad) * r, math.sin(rad) * r),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Soft sculpted winter snow cap resting gently along the top edge of a card
/// (modeled directly on the "Việc hôm nay" card in Concept 1).
class SnowDustedTopCap extends StatelessWidget {
  const SnowDustedTopCap({super.key});

  @override
  Widget build(BuildContext context) {
    if (!isFestiveEnabled(context)) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: SizedBox(
        height: 11,
        width: double.infinity,
        child: CustomPaint(painter: _SnowCapPainter(isDark: isDark)),
      ),
    );
  }
}

class _SnowCapPainter extends CustomPainter {
  const _SnowCapPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, 4.5)
      ..cubicTo(
        size.width * 0.86,
        10,
        size.width * 0.72,
        3,
        size.width * 0.56,
        7,
      )
      ..cubicTo(
        size.width * 0.40,
        10.5,
        size.width * 0.24,
        3.5,
        size.width * 0.10,
        6.5,
      )
      ..quadraticBezierTo(size.width * 0.03, 7.5, 0, 4)
      ..close();

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [
                const Color(0xFFDCE7F2).withValues(alpha: 0.26),
                const Color(0xFFDCE7F2).withValues(alpha: 0.05),
              ]
            : const [Color(0xFFE3EEF9), Color(0xFFF6F9FD)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SnowCapPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

/// Crisp vector holly sprig (two deep pine leaves + two berry dots) used on
/// festive sheet headers.
class FestiveHollyMark extends StatelessWidget {
  const FestiveHollyMark({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    if (!isFestiveEnabled(context)) return const SizedBox.shrink();
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _HollyPainter()),
    );
  }
}

class _HollyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final leafPaint = Paint()..color = const Color(0xFF1F543D);
    final leafLight = Paint()..color = const Color(0xFF2D6E52);

    final leftLeaf = Path()
      ..moveTo(s * 0.48, s * 0.46)
      ..quadraticBezierTo(s * 0.18, s * 0.16, s * 0.08, s * 0.36)
      ..quadraticBezierTo(s * 0.18, s * 0.56, s * 0.48, s * 0.46)
      ..close();
    canvas.drawPath(leftLeaf, leafPaint);

    final rightLeaf = Path()
      ..moveTo(s * 0.52, s * 0.46)
      ..quadraticBezierTo(s * 0.84, s * 0.24, s * 0.90, s * 0.50)
      ..quadraticBezierTo(s * 0.72, s * 0.72, s * 0.52, s * 0.46)
      ..close();
    canvas.drawPath(rightLeaf, leafLight);

    final berryPaint = Paint()..color = NordicPalette.hollyBerry;
    canvas.drawCircle(Offset(s * 0.44, s * 0.58), s * 0.11, berryPaint);
    canvas.drawCircle(Offset(s * 0.58, s * 0.62), s * 0.10, berryPaint);
    canvas.drawCircle(
      Offset(s * 0.42, s * 0.55),
      s * 0.03,
      Paint()..color = Colors.white.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
