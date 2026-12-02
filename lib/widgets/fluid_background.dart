import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/moto_theme.dart';

class FluidBackground extends StatefulWidget {
  final Widget child;
  final bool calmMode;

  const FluidBackground({
    super.key,
    required this.child,
    this.calmMode = false,
  });

  @override
  State<FluidBackground> createState() => _FluidBackgroundState();
}

class _FluidBackgroundState extends State<FluidBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Offset? _touchOffset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => setState(() => _touchOffset = e.localPosition),
      onPointerMove: (e) => setState(() => _touchOffset = e.localPosition),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: MotoColors.voidBlack),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _WindTunnelPainter(
                  progress: _controller.value,
                  touchOffset: _touchOffset,
                  calmFactor: widget.calmMode ? 0.5 : 1.0,
                ),
              );
            },
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _WindTunnelPainter extends CustomPainter {
  final double progress;
  final Offset? touchOffset;
  final double calmFactor;

  _WindTunnelPainter({
    required this.progress,
    required this.touchOffset,
    required this.calmFactor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress * math.pi * 2;

    final orbPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          MotoColors.electricBlue.withOpacity(0.24 * calmFactor),
          MotoColors.deepBlue.withOpacity(0.12 * calmFactor),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: touchOffset ?? Offset(size.width * 0.72, size.height * 0.25),
          radius: size.width * 0.55,
        ),
      );
    canvas.drawRect(Offset.zero & size, orbPaint);

    for (int i = 0; i < 6; i++) {
      final baseY = size.height * (0.14 + i * 0.15);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = i.isEven ? 1.6 : 1.1
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            MotoColors.deepBlue.withOpacity(0.38 * calmFactor),
            MotoColors.electricBlue.withOpacity(0.54 * calmFactor),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, baseY - 40, size.width, 80));

      final path = Path();
      const steps = 28;
      for (int s = 0; s <= steps; s++) {
        final x = (s / steps) * size.width;
        double y = baseY +
            math.sin(x * 0.012 + t + i * 0.9) * 18 +
            math.cos(x * 0.006 - t * 0.7) * 8;

        if (touchOffset != null) {
          final dx = x - touchOffset!.dx;
          final dy = y - touchOffset!.dy;
          final dist = math.sqrt(dx * dx + dy * dy);
          if (dist < 140 && dist > 1) {
            final force = math.pow(1 - dist / 140, 2).toDouble();
            y += (dy >= 0 ? 1 : -1) * force * 26 * calmFactor;
          }
        }

        if (s == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WindTunnelPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.touchOffset != touchOffset ||
        oldDelegate.calmFactor != calmFactor;
  }
}
