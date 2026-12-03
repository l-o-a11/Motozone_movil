import 'package:flutter/material.dart';

class BrandWhiteLogo extends StatelessWidget {
  final String brandId;
  final double height;

  const BrandWhiteLogo({
    super.key,
    required this.brandId,
    this.height = 28,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: Size(height * 1.15, height),
            painter: _BrandEmblemPainter(brandId: brandId),
          ),
          const SizedBox(width: 6),
          Text(
            _labelFor(brandId),
            style: TextStyle(
              color: Colors.white,
              fontSize: height * 0.48,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  String _labelFor(String id) {
    switch (id) {
      case 'mv-agusta':
        return 'AGUSTA';
      case 'bmw':
        return 'BMW';
      default:
        return id.toUpperCase();
    }
  }
}

class _BrandEmblemPainter extends CustomPainter {
  final String brandId;

  _BrandEmblemPainter({required this.brandId});

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    switch (brandId) {
      case 'mv-agusta':
        final p = Path()
          ..moveTo(w * 0.1, h * 0.8)
          ..lineTo(w * 0.3, h * 0.2)
          ..lineTo(w * 0.5, h * 0.6)
          ..lineTo(w * 0.7, h * 0.2)
          ..lineTo(w * 0.9, h * 0.8);
        canvas.drawPath(p, stroke);
        break;
      case 'yamaha':
        final c = Offset(w * 0.5, h * 0.5);
        final r = h * 0.38;
        canvas.drawCircle(c, r, stroke);
        canvas.drawLine(Offset(c.dx, c.dy - r * 0.75), Offset(c.dx, c.dy + r * 0.75), stroke);
        canvas.drawLine(Offset(c.dx - r * 0.65, c.dy - r * 0.35), Offset(c.dx + r * 0.65, c.dy + r * 0.35), stroke);
        canvas.drawLine(Offset(c.dx + r * 0.65, c.dy - r * 0.35), Offset(c.dx - r * 0.65, c.dy + r * 0.35), stroke);
        break;
      case 'honda':
        final wing = Path()
          ..moveTo(w * 0.12, h * 0.75)
          ..quadraticBezierTo(w * 0.42, h * 0.12, w * 0.9, h * 0.24)
          ..quadraticBezierTo(w * 0.65, h * 0.5, w * 0.78, h * 0.74)
          ..close();
        canvas.drawPath(wing, stroke);
        break;
      case 'bmw':
        final c = Offset(w * 0.5, h * 0.5);
        final r = h * 0.38;
        canvas.drawCircle(c, r, stroke);
        canvas.drawArc(Rect.fromCircle(center: c, radius: r), -1.57, 1.57, true, fill);
        canvas.drawArc(Rect.fromCircle(center: c, radius: r), 1.57, 1.57, true, fill);
        break;
      case 'suzuki':
        final s = Path()
          ..moveTo(w * 0.28, h * 0.28)
          ..lineTo(w * 0.75, h * 0.15)
          ..lineTo(w * 0.48, h * 0.48)
          ..lineTo(w * 0.76, h * 0.7)
          ..lineTo(w * 0.25, h * 0.85)
          ..lineTo(w * 0.52, h * 0.52)
          ..close();
        canvas.drawPath(s, fill);
        break;
      default:
        final chevron = Path()
          ..moveTo(w * 0.18, h * 0.78)
          ..lineTo(w * 0.5, h * 0.2)
          ..lineTo(w * 0.82, h * 0.78);
        canvas.drawPath(chevron, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _BrandEmblemPainter oldDelegate) =>
      oldDelegate.brandId != brandId;
}
