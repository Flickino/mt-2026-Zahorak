String _two(int n) => n.toString().padLeft(2, '0');

/// Počítadlo parkovania: `0:05:09`, `12:00:00`, `2 d 3:04:05`.
String formatElapsed(Duration d) {
  final days = d.inDays;
  final h = d.inHours % 24;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  final clock = '$h:${_two(m)}:${_two(s)}';
  return days > 0 ? '$days d $clock' : clock;
}

/// Krátko pre vety: `45 s`, `12 min`, `1 h 20 min`, `2 d 3 h`.
String formatElapsedShort(Duration d) {
  if (d.inMinutes < 1) return '${d.inSeconds} s';
  if (d.inHours < 1) return '${d.inMinutes} min';
  if (d.inDays < 1) {
    final m = d.inMinutes % 60;
    return m == 0 ? '${d.inHours} h' : '${d.inHours} h $m min';
  }
  final h = d.inHours % 24;
  return h == 0 ? '${d.inDays} d' : '${d.inDays} d $h h';
}

String formatClock(DateTime t) => '${t.hour}:${_two(t.minute)}';

/// `dnes o 14:05`, `včera o 22:10`, `13. 12. 2026 o 8:30`.
String formatSince(DateTime start, DateTime now) {
  final day = DateTime(start.year, start.month, start.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(day).inDays;
  final time = formatClock(start);
  if (diff == 0) return 'dnes o $time';
  if (diff == 1) return 'včera o $time';
  return '${start.day}. ${start.month}. ${start.year} o $time';
}

String formatCoordinates(double lat, double lon) =>
    '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}';

/// Vzdialenosť: `8 m`, `350 m`, `1,2 km`, `2 km`, `14 km`.
String formatDistance(double meters) {
  if (meters < 100) return '${meters.round()} m';
  final tens = (meters / 10).round() * 10;
  if (tens < 1000) return '$tens m';
  final km = meters / 1000;
  if (km >= 9.95) return '${km.round()} km';
  final text = km.toStringAsFixed(1).replaceAll('.', ',');
  return text.endsWith(',0')
      ? '${text.substring(0, text.length - 2)} km'
      : '$text km';
}
