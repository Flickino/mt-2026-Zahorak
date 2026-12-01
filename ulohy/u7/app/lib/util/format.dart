import '../model/temperature_unit.dart';

/// `-1°` – krátky tvar do zoznamu.
String formatTemperature(double celsius, TemperatureUnit unit) =>
    '${unit.fromCelsius(celsius).round()}°';

/// `-1 °C` – s jednotkou.
String formatTemperatureWithUnit(double celsius, TemperatureUnit unit) =>
    '${unit.fromCelsius(celsius).round()} ${unit.symbol}';

/// `-1,2 °C` – s desatinou, pre vlastné merania (rozdiely bývajú malé).
String formatTemperaturePrecise(double celsius, TemperatureUnit unit) =>
    '${unit.fromCelsius(celsius).toStringAsFixed(1).replaceAll('.', ',')} '
    '${unit.symbol}';

/// „1 meranie“, „3 merania“, „5 meraní“.
String formatMeasurementCount(int count) => switch (count) {
  1 => '1 meranie',
  2 || 3 || 4 => '$count merania',
  _ => '$count meraní',
};

/// „práve teraz“, „pred 5 min“, „pred 3 h“, inak dátum a čas.
String formatAge(DateTime time, {DateTime? now}) {
  final age = (now ?? DateTime.now()).difference(time);
  if (age.inMinutes < 1) return 'práve teraz';
  if (age.inMinutes < 60) return 'pred ${age.inMinutes} min';
  if (age.inHours < 24) return 'pred ${age.inHours} h';
  return '${time.day}. ${time.month}. ${formatClock(time)}';
}

String formatClock(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

const _weekdays = ['Po', 'Ut', 'St', 'Št', 'Pi', 'So', 'Ne'];

/// „Dnes“, „Zajtra“, inak skratka dňa s dátumom (`Pi 4. 12.`).
String formatDay(DateTime date, DateTime today) {
  final days = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  if (days == 0) return 'Dnes';
  if (days == 1) return 'Zajtra';
  return '${_weekdays[date.weekday - 1]} ${date.day}. ${date.month}.';
}
