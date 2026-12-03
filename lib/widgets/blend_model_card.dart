import 'package:flutter/material.dart';
import '../theme/moto_theme.dart';
import 'flame_model_preview.dart';

class BlendModelViewerCard extends StatelessWidget {
  final String modelName;
  final String modelPath;
  final String category;
  final VoidCallback? onTapOpen3D;

  const BlendModelViewerCard({
    super.key,
    required this.modelName,
    required this.modelPath,
    this.category = 'Modelo 3D',
    this.onTapOpen3D,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: const Color(0xFF0F172A),
        border: Border.all(
          color: MotoColors.electricBlue.withValues(alpha: 0.6),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: MotoColors.electricBlue.withValues(alpha: 0.2),
            blurRadius: 14,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: MotoColors.electricBlue,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    category.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    modelName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFE2E8F0),
                    ),
                  ),
                ),
                if (onTapOpen3D != null)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Abrir modelo 3D',
                    onPressed: onTapOpen3D,
                    icon: const Icon(Icons.open_in_full, size: 18),
                  ),
              ],
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: FlameModelPreview(assetPath: modelPath, height: 190),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 9, 14, 11),
            child: Row(
              children: [
                const Icon(
                  Icons.view_in_ar,
                  size: 14,
                  color: Color(0xFFA5B4FC),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Arrastra el modelo para girarlo · GLB optimizado para móvil',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFFA5B4FC),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
