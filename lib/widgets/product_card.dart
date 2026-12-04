import 'package:flutter/material.dart';
import '../data/moto_data.dart';
import '../models/product.dart';
import '../screens/product_detail_screen.dart';
import '../state/moto_store.dart';
import '../theme/moto_theme.dart';

class ProductCard extends StatelessWidget {
  final MotoProduct product;

  const ProductCard({super.key, required this.product});

  IconData _iconForCategory(String category) {
    switch (category) {
      case 'Frenos':
        return Icons.album_outlined;
      case 'Suspensión':
        return Icons.tune;
      case 'Transmisión':
        return Icons.settings;
      case 'Iluminación':
        return Icons.wb_incandescent_outlined;
      case 'Sistema eléctrico':
        return Icons.bolt;
      case 'Lubricantes':
        return Icons.water_drop_outlined;
      case 'Cascos y protección':
        return Icons.sports_motorsports_outlined;
      case 'Llantas y neumáticos':
        return Icons.tire_repair;
      default:
        return Icons.build_circle_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = MotoStoreProvider.of(context);
    final isCompatible = product.compatibleBrands.contains(
      store.selectedBrandId,
    );

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailScreen(product: product),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0x991A1953), Color(0xE6080616)],
          ),
          border: Border.all(color: MotoColors.electricBlue.withOpacity(0.35)),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 5,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: MotoColors.electricBlue.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: MotoColors.electricBlue.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    product.badge,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFC7D2FE),
                    ),
                  ),
                ),
                if (product.has3dModel)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.cyanAccent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.cyanAccent, width: 0.8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.view_in_ar,
                          size: 10,
                          color: Colors.cyanAccent,
                        ),
                        SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            '3D BLENDER',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: Colors.cyanAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (product.discountPercent > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: MotoColors.electricBlue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '-${product.discountPercent}%',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              height: 76,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: MotoColors.voidBlack,
                border: Border.all(
                  color: MotoColors.deepBlue.withOpacity(0.45),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _iconForCategory(product.category),
                    color: const Color(0xFFA5B4FC),
                    size: 30,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.sku,
                    style: const TextStyle(
                      fontSize: 10,
                      fontFamily: 'monospace',
                      color: Colors.white60,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    product.partBrand.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF818CF8),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Row(
                  children: [
                    const Icon(Icons.star, size: 13, color: Colors.amber),
                    const SizedBox(width: 2),
                    Text(
                      product.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              product.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  isCompatible ? Icons.check_circle : Icons.info_outline,
                  size: 13,
                  color: isCompatible ? Colors.greenAccent : Colors.white54,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    isCompatible
                        ? 'Compatible ${store.activeBrand.name}'
                        : 'Otra compatibilidad',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isCompatible ? Colors.greenAccent : Colors.white60,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              formatCOP(product.price),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: MotoColors.electricBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  store.addToCart(product);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: MotoColors.darkBlue,
                      content: Text('${product.name} agregado al carrito'),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                },
                icon: const Icon(Icons.add_shopping_cart, size: 15),
                label: const Text(
                  'Agregar',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
