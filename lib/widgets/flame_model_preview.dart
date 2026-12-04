import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import '../theme/moto_theme.dart';

class FlameModelPreview extends StatelessWidget {
  final String assetPath;
  final double height;
  final Color backgroundColor;
  final bool inspection;

  const FlameModelPreview({
    super.key,
    required this.assetPath,
    this.height = 190,
    this.backgroundColor = const Color(0xFF0F172A),
  });

  @override
  Widget build(BuildContext context) {
    final game = _game;
    if (game == null) {
      return SizedBox(
        height: widget.height,
        child: const Center(child: Text('Vista 3D no disponible')),
      );
    }
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ModelViewer(
            src: assetPath,
            alt: 'Modelo 3D de repuesto para motocicleta',
            backgroundColor: backgroundColor,
            autoRotate: true,
            cameraControls: true,
            disableZoom: false,
            ar: false,
            loading: Loading.eager,
            reveal: Reveal.auto,
            shadowIntensity: 1,
          ),
          Positioned(
            bottom: 8,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: MotoColors.electricBlue.withValues(alpha: 0.4),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.rotate_right, size: 12, color: Colors.cyanAccent),
                  SizedBox(width: 4),
                  Text(
                    'Modelo 3D interactivo · Gira para explorar',
                    style: TextStyle(
                      fontSize: 9,
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
