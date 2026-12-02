class MotorcycleModel {
  final String id;
  final String brandId;
  final String name;
  final List<String> displacements;
  final List<int> years;
  final String segment;
  final bool hasSpecificModel;
  final String modelLabel;
  final String power;
  final String weight;

  const MotorcycleModel({
    required this.id,
    required this.brandId,
    required this.name,
    required this.displacements,
    required this.years,
    required this.segment,
    required this.hasSpecificModel,
    required this.modelLabel,
    required this.power,
    required this.weight,
  });
}
