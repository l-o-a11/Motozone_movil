import 'package:flutter/material.dart';
import '../data/moto_data.dart';
import '../state/moto_store.dart';
import '../theme/moto_theme.dart';
import '../widgets/product_card.dart';

class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MotoStoreProvider.of(context);
    final query = store.catalogQuery.trim().toLowerCase();

    final filtered = kProducts.where((p) {
      if (query.isNotEmpty) {
        final match =
            p.name.toLowerCase().contains(query) ||
            p.sku.toLowerCase().contains(query) ||
            p.partBrand.toLowerCase().contains(query) ||
            p.category.toLowerCase().contains(query);
        if (!match) return false;
      }
      if (store.catalogBrandFilter.isNotEmpty &&
          !p.compatibleBrands.contains(store.catalogBrandFilter)) {
        return false;
      }
      if (store.catalogCategoryFilter != 'Todas' &&
          p.category != store.catalogCategoryFilter) {
        return false;
      }
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            onChanged: store.setCatalogQuery,
            decoration: InputDecoration(
              hintText: 'Buscar repuesto, SKU o marca...',
              prefixIcon: const Icon(Icons.search, color: Color(0xFFA5B4FC)),
              filled: true,
              fillColor: MotoColors.cardSurface,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: MotoColors.electricBlue.withOpacity(0.4),
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text(
                    'Todas las marcas',
                    style: TextStyle(fontSize: 11),
                  ),
                  selected: store.catalogBrandFilter.isEmpty,
                  selectedColor: MotoColors.electricBlue,
                  onSelected: (_) => store.setCatalogBrandFilter(''),
                ),
              ),
              ...kBrands.map((b) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(b.name, style: const TextStyle(fontSize: 11)),
                    selected: store.catalogBrandFilter == b.id,
                    selectedColor: MotoColors.electricBlue,
                    onSelected: (_) => store.setCatalogBrandFilter(b.id),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: kProductCategories.map((cat) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(cat, style: const TextStyle(fontSize: 11)),
                  selected: store.catalogCategoryFilter == cat,
                  selectedColor: MotoColors.deepBlue,
                  onSelected: (_) => store.setCatalogCategoryFilter(cat),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('No hay repuestos con estos filtros'),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: store.resetCatalogFilters,
                        child: const Text('Limpiar filtros'),
                      ),
                    ],
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final textScale =
                        MediaQuery.textScalerOf(context).scale(13) / 13;
                    final twoColumns =
                        constraints.maxWidth >=
                        344 * textScale.clamp(1.0, 1.25);
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: twoColumns
                          ? (filtered.length + 1) ~/ 2
                          : filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, row) {
                        if (!twoColumns) {
                          return IntrinsicHeight(
                            child: ProductCard(product: filtered[row]),
                          );
                        }
                        final first = row * 2;
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: ProductCard(product: filtered[first]),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: first + 1 < filtered.length
                                    ? ProductCard(product: filtered[first + 1])
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
