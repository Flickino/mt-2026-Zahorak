/// `1:05` – trvanie tréningu.
String formatDuration(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

/// `7. 12. 2026 18:05`
String formatDateTime(DateTime t) =>
    '${t.day}. ${t.month}. ${t.year} ${t.hour}:${t.minute.toString().padLeft(2, '0')}';

/// „1 klik“, „3 kliky“, „5 klikov“.
String formatReps(int n) => switch (n) {
  1 => '1 klik',
  2 || 3 || 4 => '$n kliky',
  _ => '$n klikov',
};
