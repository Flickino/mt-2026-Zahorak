/// Jedno vlastné meranie – teplota, ktorú appka videla pri obnove.
class Measurement {
  /// Čas merania podľa servera (miestny čas mesta, ako v [Weather]).
  final DateTime time;
  final double temperature;
  final int weatherCode;

  const Measurement({
    required this.time,
    required this.temperature,
    required this.weatherCode,
  });
}
