class ProductSpec {
  final String label;
  final String value;

  const ProductSpec({required this.label, required this.value});
}

class MotoProduct {
  final String id;
  final String sku;
  final String name;
  final String partId;
  final String category;
  final String partBrand;
  final List<String> compatibleBrands;
  final List<String> compatibleModels;
  final int price;
  final int? originalPrice;
  final int discountPercent;
  final String stockStatus;
  final int stockCount;
  final double rating;
  final int reviewsCount;
  final String warranty;
  final String badge;
  final String description;
  final List<ProductSpec> specs;
  final String? blendModelFile;
  final String? blendModelPath;

  const MotoProduct({
    required this.id,
    required this.sku,
    required this.name,
    required this.partId,
    required this.category,
    required this.partBrand,
    required this.compatibleBrands,
    required this.compatibleModels,
    required this.price,
    this.originalPrice,
    this.discountPercent = 0,
    required this.stockStatus,
    required this.stockCount,
    required this.rating,
    required this.reviewsCount,
    required this.warranty,
    required this.badge,
    required this.description,
    required this.specs,
    this.blendModelFile,
    this.blendModelPath,
  });

  bool get has3dModel => blendModelFile != null && blendModelFile!.isNotEmpty;
}
