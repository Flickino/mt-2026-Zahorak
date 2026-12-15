/// Jedno parkovanie: kde auto stojí a odkedy.
///
/// Ukladá sa čas začiatku, nie počítadlo – dĺžka parkovania sa vždy dopočíta
/// z aktuálneho času, takže ju reštart appky neovplyvní.
class Parking {
  const Parking({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.startedAt,
  });

  final double latitude;
  final double longitude;

  /// Presnosť polohy v metroch (polomer).
  final double accuracy;
  final DateTime startedAt;

  Duration elapsed(DateTime now) {
    final d = now.difference(startedAt);
    return d.isNegative ? Duration.zero : d;
  }

  Map<String, Object> toJson() => {
    'lat': latitude,
    'lon': longitude,
    'acc': accuracy,
    'start': startedAt.toUtc().millisecondsSinceEpoch,
  };

  factory Parking.fromJson(Map<String, dynamic> json) => Parking(
    latitude: (json['lat'] as num).toDouble(),
    longitude: (json['lon'] as num).toDouble(),
    accuracy: (json['acc'] as num).toDouble(),
    startedAt: DateTime.fromMillisecondsSinceEpoch(
      json['start'] as int,
      isUtc: true,
    ).toLocal(),
  );

  @override
  bool operator ==(Object other) =>
      other is Parking &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.accuracy == accuracy &&
      other.startedAt == startedAt;

  @override
  int get hashCode => Object.hash(latitude, longitude, accuracy, startedAt);
}
