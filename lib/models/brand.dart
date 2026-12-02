class MotoBrand {
  final String id;
  final String name;
  final String shortCode;
  final String country;
  final String tagline;
  final bool featured;

  const MotoBrand({
    required this.id,
    required this.name,
    required this.shortCode,
    required this.country,
    required this.tagline,
    this.featured = false,
  });
}
