import 'package:flutter_test/flutter_test.dart';
import 'package:motozone_flutter/data/moto_data.dart';
import 'package:motozone_flutter/main.dart';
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

  testWidgets('MotozoneApp renderiza navegación móvil y acceso al juego', (tester) async {
    await tester.pumpWidget(const MotozoneApp());
    expect(find.text('MOTOZONE 3D'), findsOneWidget);
    expect(find.text('Juego'), findsOneWidget);
    expect(find.text('Marcas'), findsNothing);
  });
}
