/// Mesto, ktoré si používateľ pridal.
///
/// `id` je identifikátor z geocoding API Open-Meteo – jednoznačný, takže
/// zabráni pridaniu toho istého mesta dvakrát.
class City {
  final int id;
  final String name;
  final String? admin1;
  final String? country;
  final double latitude;
  final double longitude;

  const City({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.admin1,
    this.country,
  });

  /// „Trnavský, Slovensko“ – kraj a krajina pod názvom mesta.
  String get subtitle => [admin1, country]
      .whereType<String>()
      .where((part) => part.isNotEmpty && part != name)
      .join(', ');

  factory City.fromGeocoding(Map<String, dynamic> json) {
    return City(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      admin1: json['admin1'] as String?,
      country: json['country'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }

  @override
  bool operator ==(Object other) => other is City && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
