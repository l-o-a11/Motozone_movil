import 'package:flutter/material.dart';
import '../data/moto_data.dart';
import '../models/motorcycle_part.dart';
import '../state/moto_store.dart';
import '../theme/moto_theme.dart';
import '../widgets/blend_model_card.dart';
import 'product_detail_screen.dart';

class ExplorerScreen extends StatefulWidget {
  const ExplorerScreen({super.key});

  @override
  State<ExplorerScreen> createState() => _ExplorerScreenState();
}

class _ExplorerScreenState extends State<ExplorerScreen> {
  bool _showHotspots = true;
  bool _blueprintMode = false;

  void _openPartBottomSheet(BuildContext context, MotorcyclePart part) {
    final store = MotoStoreProvider.of(context);
    final matchingProducts = kProducts
        .where((p) => p.partId == part.id)
        .toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: MotoColors.voidBlack,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: MotoColors.electricBlue),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.58,
          maxChildSize: 0.88,
          minChildSize: 0.4,
          builder: (_, controller) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: CustomScrollView(
                controller: controller,
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 15,
                              backgroundColor: MotoColors.electricBlue,
                              child: Text(
                                '${part.number}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    part.name,
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    'Sistema: ${part.systemGroup}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFFA5B4FC),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          part.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                        if (matchingProducts.any((p) => p.has3dModel)) ...[
                          const SizedBox(height: 8),
                          BlendModelViewerCard(
                            modelName: matchingProducts
                                .firstWhere((p) => p.has3dModel)
                                .name,
                            modelPath: matchingProducts
                                .firstWhere((p) => p.has3dModel)
                                .blendModelPath!,
                          ),
                        ],
                        const SizedBox(height: 12),
                        Text(
                          'Repuestos disponibles (${matchingProducts.length})',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF818CF8),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                  SliverList.separated(
                    itemCount: matchingProducts.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final prod = matchingProducts[idx];
                      final compat = prod.compatibleBrands.contains(
                        store.selectedBrandId,
                      );
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: MotoColors.darkBlue.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: MotoColors.electricBlue.withOpacity(0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () {
                                  Navigator.pop(ctx);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ProductDetailScreen(product: prod),
                                    ),
                                  );
                                },
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${prod.partBrand} · ${compat ? "Compatible ${store.activeBrand.name}" : "Referencia general"}',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: compat
                                            ? Colors.greenAccent
                                            : Colors.white60,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      prod.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${formatCOP(prod.price)} · ${prod.stockStatus}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFC7D2FE),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: MotoColors.electricBlue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () {
                                store.addToCart(prod);
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: MotoColors.darkBlue,
                                    content: Text(
                                      '${prod.name} agregado al carrito',
                                    ),
                                  ),
                                );
                              },
                              child: const Text(
                                '+ Carrito',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = MotoStoreProvider.of(context);
    final selectedPart = kMotorcycleParts.firstWhere(
      (p) => p.id == store.selectedPartId,
      orElse: () => kMotorcycleParts.first,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                store.activeModel.id == 'agusta-bravo-1000-rr'
                    ? 'Agusta Bravo 1000 RR (2D)'
                    : '${store.activeBrand.name} ${store.activeModel.name} (Ref. 2D)',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
            Row(
              children: [
                FilterChip(
                  label: const Text('Blueprint', style: TextStyle(fontSize: 11)),
                  selected: _blueprintMode,
                  selectedColor: MotoColors.electricBlue,
                  onSelected: (v) => setState(() => _blueprintMode = v),
                ),
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Mostrar/Ocultar puntos',
                  onPressed: () => setState(() => _showHotspots = !_showHotspots),
                  icon: Icon(
                    _showHotspots ? Icons.visibility : Icons.visibility_off,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 250,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: MotoColors.voidBlack,
            border: Border.all(
              color: MotoColors.electricBlue.withOpacity(0.45),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InteractiveViewer(
            minScale: 1.0,
            maxScale: 2.8,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ColorFiltered(
                      colorFilter: _blueprintMode
                          ? const ColorFilter.mode(
                              MotoColors.electricBlue,
                              BlendMode.color,
                            )
                          : const ColorFilter.mode(
                              Colors.transparent,
                              BlendMode.multiply,
                            ),
                      child: Image.asset(
                        'assets/images/agusta-bravo-1000rr.jpg',
                        fit: BoxFit.contain,
                      ),
                    ),
                    if (_showHotspots)
                      ...kMotorcycleParts.map((part) {
                        final active = part.id == store.selectedPartId;
                        return Positioned(
                          left: part.hotspotX * w - 12,
                          top: part.hotspotY * h - 12,
                          child: GestureDetector(
                            onTap: () {
                              store.selectPart(part.id);
                              _openPartBottomSheet(context, part);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: active ? 26 : 22,
                              height: active ? 26 : 22,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active
                                    ? MotoColors.electricBlue
                                    : MotoColors.voidBlack.withOpacity(0.85),
                                border: Border.all(
                                  color: MotoColors.electricBlue,
                                  width: active ? 2.5 : 1.5,
                                ),
                                boxShadow: active
                                    ? [
                                        BoxShadow(
                                          color: MotoColors.electricBlue.withOpacity(0.8),
                                          blurRadius: 10,
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${part.number}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Pellizca para hacer zoom y toca cualquiera de los 18 puntos para ver repuestos.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: Colors.white60),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: MotoColors.darkBlue.withOpacity(0.45),
            border: Border.all(
              color: MotoColors.electricBlue.withOpacity(0.45),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${selectedPart.number}. ${selectedPart.name}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selectedPart.description,
                      style: const TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: MotoColors.electricBlue,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _openPartBottomSheet(context, selectedPart),
                child: const Text('Ver piezas'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Leyenda de 18 Partes Seleccionables',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kMotorcycleParts.map((part) {
            final active = part.id == store.selectedPartId;
            return ChoiceChip(
              label: Text(
                '${part.number}. ${part.name}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
              selected: active,
              selectedColor: MotoColors.electricBlue,
              backgroundColor: MotoColors.cardSurface,
              onSelected: (_) {
                store.selectPart(part.id);
                _openPartBottomSheet(context, part);
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}
