import 'product.dart';

class CartItem {
  final MotoProduct product;
  final int quantity;
  final String? addedForBike;

  const CartItem({
    required this.product,
    required this.quantity,
    this.addedForBike,
  });

  CartItem copyWith({int? quantity}) {
    return CartItem(
      product: product,
      quantity: quantity ?? this.quantity,
      addedForBike: addedForBike,
    );
  }

  int get subtotal => product.price * quantity;
}
