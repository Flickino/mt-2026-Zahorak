/// Chyby formy, ktoré tréner rozpozná a ohlási hlasom.
enum FormIssue {
  hipsSagging(label: 'Prepadnuté boky', cue: 'Zdvihni boky, telo drž rovno.'),
  hipsPiked(label: 'Zadok príliš hore', cue: 'Stiahni zadok, telo drž rovno.'),
  notDeepEnough(
    label: 'Málo dole',
    cue: 'Choď nižšie, lakte aspoň do pravého uhla.',
  ),
  noLockout(label: 'Nevystreté ruky hore', cue: 'Hore celkom vystri ruky.');

  /// Krátky názov do výsledkov a histórie.
  final String label;

  /// Čo tréner povie nahlas.
  final String cue;

  const FormIssue({required this.label, required this.cue});
}
