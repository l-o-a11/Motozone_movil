import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motozone_flutter/data/moto_data.dart';
import 'package:motozone_flutter/main.dart';
import 'package:motozone_flutter/screens/catalog_screen.dart';
import 'package:motozone_flutter/state/moto_store.dart';

void main() {
  test('Catálogo contiene las 11 marcas y 18 partes interactivas', () {
    expect(kBrands.length, 11);
    expect(kMotorcycleParts.length, 18);
    expect(kProducts.isNotEmpty, true);
  });

  test('MotoStore agrega y actualiza cantidades en carrito', () {
    final store = MotoStore();
    expect(store.totalCartCount, 0);

    store.addToCart(kProducts.first);
    expect(store.totalCartCount, 1);

    store.updateCartQuantity(kProducts.first.id, 3);
    expect(store.totalCartCount, 3);

    store.clearCart();
    expect(store.totalCartCount, 0);
  });

  testWidgets('MotozoneApp conserva la navegación sin Flutter GPU', (
    tester,
  ) async {
    await tester.pumpWidget(const MotozoneApp());
    expect(find.text('MOTOZONE 3D'), findsOneWidget);
    expect(find.text('Juego'), findsOneWidget);
    expect(find.text('Marcas'), findsNothing);

    await tester.tap(find.text('Juego'));
    await tester.pump();
    expect(
      find.text('El juego 3D requiere Flutter GPU e Impeller.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  for (final (width, scale) in [(360.0, 1.0), (320.0, 1.4)]) {
    testWidgets(
      'Las etiquetas del catálogo caben a $width dp con escala $scale',
      (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final product = kProducts.firstWhere(
          (product) =>
              product.badge == 'Destacado' &&
              product.has3dModel &&
              product.discountPercent > 0,
        );
        final store = MotoStore()..setCatalogQuery(product.sku);
        addTearDown(store.dispose);
        await tester.pumpWidget(
          MotoStoreProvider(
            store: store,
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: const Scaffold(body: CatalogScreen()),
            ),
          ),
        );

        expect(find.text('Destacado'), findsOneWidget);
        expect(find.text('3D BLENDER'), findsOneWidget);
        expect(find.text('-${product.discountPercent}%'), findsOneWidget);
      },
    );
  }
}
