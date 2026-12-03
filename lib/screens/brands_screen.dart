import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/moto_data.dart';
import '../state/moto_store.dart';
import '../theme/moto_theme.dart';
import '../widgets/brand_logo_painter.dart';

class BrandsScreen extends StatefulWidget {
  final VoidCallback onBrandSelectedNavigateToCatalog;

  const BrandsScreen({
    super.key,
    required this.onBrandSelectedNavigateToCatalog,
  });

  @override
  State<BrandsScreen> createState() => _BrandsScreenState();
}

class _BrandsScreenState extends State<BrandsScreen> {
  static const int _totalFrames = 12;
  int _frame = 0;
  bool _playing = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 220), (_) {
      if (mounted && _playing) {
        setState(() => _frame = (_frame + 1) % _totalFrames);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = MotoStoreProvider.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: MotoColors.cardSurface.withOpacity(0.92),
            border: Border.all(
              color: MotoColors.electricBlue.withOpacity(0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: MotoColors.electricBlue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'FRAME ${(_frame + 1).toString().padLeft(2, '0')} / $_totalFrames',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                        onPressed: () => setState(() => _playing = !_playing),
                      ),
                      IconButton(
                        icon: const Icon(Icons.skip_next),
                        onPressed: () => setState(() {
                          _playing = false;
                          _frame = (_frame + 1) % _totalFrames;
                        }),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 120,
                width: double.infinity,
                child: CustomPaint(
                  painter: _KeyframeBikePainter(
                    frame: _frame,
                    totalFrames: _totalFrames,
                    brandLabel: store.activeBrand.name.toUpperCase(),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              BrandWhiteLogo(brandId: store.activeBrand.id, height: 26),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Toca una marca para ver sus repuestos automáticamente',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.25,
          ),
          itemCount: kBrands.length,
          itemBuilder: (_, idx) {
            final brand = kBrands[idx];
            final active = brand.id == store.selectedBrandId;
            return InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                store.selectBrand(brand.id);
                store.setCatalogBrandFilter(brand.id);
                widget.onBrandSelectedNavigateToCatalog();
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: active
                      ? MotoColors.electricBlue.withOpacity(0.22)
                      : MotoColors.darkBlue.withOpacity(0.38),
                  border: Border.all(
                    color: active
                        ? MotoColors.electricBlue
                        : MotoColors.electricBlue.withOpacity(0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    BrandWhiteLogo(brandId: brand.id, height: 22),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          brand.country,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFFA5B4FC),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          brand.tagline,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: Colors.white70),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _KeyframeBikePainter extends CustomPainter {
  final int frame;
  final int totalFrames;
  final String brandLabel;

  _KeyframeBikePainter({
    required this.frame,
    required this.totalFrames,
    required this.brandLabel,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final wheelAngle = (frame * 30) * math.pi / 180;
    final wheelPaint = Paint()
      ..color = MotoColors.electricBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final spokePaint = Paint()
      ..color = const Color(0xFFA5B4FC)
      ..strokeWidth = 1.6;

    final rear = Offset(size.width * 0.24, size.height * 0.68);
    final front = Offset(size.width * 0.76, size.height * 0.68);
    const radius = 26.0;

    for (final center in [rear, front]) {
      canvas.drawCircle(center, radius, wheelPaint);
      for (int s = 0; s < 5; s++) {
        final a = wheelAngle + (s * 72 * math.pi / 180);
        canvas.drawLine(
          center,
          Offset(
            center.dx + math.cos(a) * radius,
            center.dy + math.sin(a) * radius,
          ),
          spokePaint,
        );
      }
    }

    final chassisPaint = Paint()
      ..color = Colors.white.withOpacity(0.35 + (frame / totalFrames) * 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;

    final path = Path()
      ..moveTo(rear.dx, rear.dy)
      ..lineTo(size.width * 0.36, size.height * 0.38)
      ..lineTo(size.width * 0.58, size.height * 0.34)
      ..lineTo(front.dx, front.dy);
    canvas.drawPath(path, chassisPaint);

    if (frame >= 4) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(size.width * 0.48, size.height * 0.62),
          width: 48,
          height: 26,
        ),
        Paint()..color = MotoColors.electricBlue.withOpacity(0.35),
      );
    }

    final tp = TextPainter(
      text: TextSpan(
        text: brandLabel,
        style: TextStyle(
          color: Colors.white.withOpacity(0.4 + (frame / totalFrames) * 0.6),
          fontWeight: FontWeight.w900,
          letterSpacing: 3,
          fontSize: 13,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((size.width - tp.width) / 2, 8));
  }

  @override
  bool shouldRepaint(covariant _KeyframeBikePainter oldDelegate) =>
      oldDelegate.frame != frame || oldDelegate.brandLabel != brandLabel;
}
