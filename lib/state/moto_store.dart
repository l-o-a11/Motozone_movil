import 'package:flutter/material.dart';
import '../data/moto_data.dart';
import '../models/brand.dart';
import '../models/cart_item.dart';
import '../models/motorcycle.dart';
import '../models/product.dart';

class MotoStore extends ChangeNotifier {
  final List<CartItem> _cartItems = [];
  String _selectedBrandId = 'mv-agusta';
  String _selectedModelId = 'agusta-bravo-1000-rr';
  String _selectedDisplacement = '998 cc';
  int _selectedYear = 2026;
  String _selectedPartId = 'motor';

  String _catalogBrandFilter = '';
  String _catalogCategoryFilter = 'Todas';
  String _catalogQuery = '';

  int _bestGameScore = 0;

  List<CartItem> get cartItems => List.unmodifiable(_cartItems);
  String get selectedBrandId => _selectedBrandId;
  String get selectedModelId => _selectedModelId;
  String get selectedDisplacement => _selectedDisplacement;
  int get selectedYear => _selectedYear;
  String get selectedPartId => _selectedPartId;
  String get catalogBrandFilter => _catalogBrandFilter;
  String get catalogCategoryFilter => _catalogCategoryFilter;
  String get catalogQuery => _catalogQuery;
  int get bestGameScore => _bestGameScore;

  MotoBrand get activeBrand => kBrands.firstWhere(
        (b) => b.id == _selectedBrandId,
        orElse: () => kBrands.first,
      );

  MotorcycleModel get activeModel => kMotorcycles.firstWhere(
        (m) => m.id == _selectedModelId,
        orElse: () => kMotorcycles.first,
      );

  int get totalCartCount =>
      _cartItems.fold(0, (sum, item) => sum + item.quantity);

  int get cartSubtotal =>
      _cartItems.fold(0, (sum, item) => sum + item.subtotal);

  void selectBrand(String brandId) {
    _selectedBrandId = brandId;
    final models = kMotorcycles.where((m) => m.brandId == brandId).toList();
    if (models.isNotEmpty) {
      _selectedModelId = models.first.id;
      _selectedDisplacement = models.first.displacements.first;
      _selectedYear = models.first.years.first;
    }
    notifyListeners();
  }

  void selectModel(String modelId) {
    _selectedModelId = modelId;
    final model = kMotorcycles.firstWhere(
      (m) => m.id == modelId,
      orElse: () => kMotorcycles.first,
    );
    _selectedDisplacement = model.displacements.first;
    _selectedYear = model.years.first;
    notifyListeners();
  }

  void selectDisplacement(String cc) {
    _selectedDisplacement = cc;
    notifyListeners();
  }

  void selectYear(int year) {
    _selectedYear = year;
    notifyListeners();
  }

  void selectPart(String partId) {
    _selectedPartId = partId;
    notifyListeners();
  }

  void setCatalogBrandFilter(String brandId) {
    _catalogBrandFilter = brandId;
    notifyListeners();
  }

  void setCatalogCategoryFilter(String category) {
    _catalogCategoryFilter = category;
    notifyListeners();
  }

  void setCatalogQuery(String query) {
    _catalogQuery = query;
    notifyListeners();
  }

  void resetCatalogFilters() {
    _catalogBrandFilter = '';
    _catalogCategoryFilter = 'Todas';
    _catalogQuery = '';
    notifyListeners();
  }

  void addToCart(MotoProduct product, {int quantity = 1}) {
    final idx = _cartItems.indexWhere((c) => c.product.id == product.id);
    if (idx >= 0) {
      _cartItems[idx] = _cartItems[idx].copyWith(
        quantity: _cartItems[idx].quantity + quantity,
      );
    } else {
      _cartItems.add(
        CartItem(
          product: product,
          quantity: quantity,
          addedForBike: '${activeBrand.name} ${activeModel.name}',
        ),
      );
    }
    notifyListeners();
  }

  void updateCartQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      removeFromCart(productId);
      return;
    }
    final idx = _cartItems.indexWhere((c) => c.product.id == productId);
    if (idx >= 0) {
      _cartItems[idx] = _cartItems[idx].copyWith(quantity: quantity);
      notifyListeners();
    }
  }

  void removeFromCart(String productId) {
    _cartItems.removeWhere((c) => c.product.id == productId);
    notifyListeners();
  }

  void clearCart() {
    _cartItems.clear();
    notifyListeners();
  }

  void submitGameScore(int score) {
    if (score > _bestGameScore) {
      _bestGameScore = score;
      notifyListeners();
    }
  }
}

class MotoStoreProvider extends InheritedNotifier<MotoStore> {
  const MotoStoreProvider({
    super.key,
    required MotoStore store,
    required super.child,
  }) : super(notifier: store);

  static MotoStore of(BuildContext context) {
    final provider =
        context.dependOnInheritedWidgetOfExactType<MotoStoreProvider>();
    assert(provider != null, 'MotoStoreProvider not found in context');
    return provider!.notifier!;
  }
}
