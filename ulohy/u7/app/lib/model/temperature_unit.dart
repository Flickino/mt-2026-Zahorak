/// Jednotka zobrazenia teploty. Dáta sa sťahujú aj ukladajú **vždy v °C**,
/// prepočítava sa až pri zobrazení – zmena jednotky tak nepotrebuje sieť
/// a uložená cache zostáva platná.
enum TemperatureUnit {
  celsius('°C'),
  fahrenheit('°F');

  final String symbol;
  const TemperatureUnit(this.symbol);

  double fromCelsius(double celsius) => switch (this) {
        TemperatureUnit.celsius => celsius,
        TemperatureUnit.fahrenheit => celsius * 9 / 5 + 32,
      };
}
