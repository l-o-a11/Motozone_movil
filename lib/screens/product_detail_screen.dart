import 'package:flutter/material.dart';
import '../data/moto_data.dart';
import '../models/product.dart';
import '../state/moto_store.dart';
import '../theme/moto_theme.dart';
import '../widgets/blend_model_card.dart';
import '../widgets/fluid_background.dart';

class ProductDetailScreen extends StatefulWidget {
  final MotoProduct product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    final store = MotoStoreProvider.of(context);
    final p = widget.product;

    return Scaffold(
      appBar: AppBar(title: Text(p.partBrand)),
      body: FluidBackground(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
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
                  Text(
                    '${p.category.toUpperCase()} · REF: ${p.sku}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFA5B4FC),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    formatCOP(p.price),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFC7D2FE),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    p.description,
                    style: const TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                  if (p.has3dModel) ...[
                    const SizedBox(height: 14),
                    BlendModelViewerCard(
                      modelName: p.blendModelFile!,
                      modelPath: p.blendModelPath!,
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    'Modelos compatibles: ${p.compatibleModels.join(' · ')}',
                    style: const TextStyle(fontSize: 12, color: Colors.greenAccent),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Garantía: ${p.warranty} · ${p.stockStatus}',
                    style: const TextStyle(fontSize: 12, color: Colors.white60),
                  ),
                  const Divider(height: 28, color: Color(0x332F2FE4)),
                  const Text(
                    'Especificaciones Técnicas',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 8),
                  ...p.specs.map(
                    (s) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(s.label, style: const TextStyle(color: Colors.white60)),
                          Text(s.value, style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MotoColors.electricBlue),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                if (_qty > 1) setState(() => _qty--);
                              },
                              icon: const Icon(Icons.remove),
                            ),
                            Text('$_qty', style: const TextStyle(fontWeight: FontWeight.bold)),
                            IconButton(
                              onPressed: () => setState(() => _qty++),
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: MotoColors.electricBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () {
                            store.addToCart(p, quantity: _qty);
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.shopping_cart),
                          label: const Text(
                            'AGREGAR AL CARRITO',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
