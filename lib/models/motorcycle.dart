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
  final String? blendModelFile;
  final String? blendModelPath;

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
    this.blendModelFile,
    this.blendModelPath,
  });

  bool get has3dModel => blendModelFile != null && blendModelFile!.isNotEmpty;
}
