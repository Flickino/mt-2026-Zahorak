/// Pripomienky parkovacieho lístka (notifikácie pred a pri vypršaní).
abstract class TicketReminder {
  /// Naplánuje pripomienky pre lístok platný do [paidUntil]; staré zruší.
  Future<void> schedule(DateTime paidUntil, {required DateTime now});
  Future<void> cancel();

  /// Môžu pripomienky chodiť presne? (Android 14+: povolenie „Budíky
  /// a pripomenutia“; bez neho ich systém môže posunúť až o hodinu.)
  Future<bool> canBeExact();

  /// Otvorí systémové nastavenie presných pripomienok.
  Future<void> requestExact();
}

/// Bez notifikácií (testy, nepodporovaná platforma).
class NoTicketReminder implements TicketReminder {
  const NoTicketReminder();

  @override
  Future<void> schedule(DateTime paidUntil, {required DateTime now}) async {}

  @override
  Future<void> cancel() async {}

  @override
  Future<bool> canBeExact() async => true;

  @override
  Future<void> requestExact() async {}
}

/// Kedy pripomínať: 10 min pred koncom a pri vypršaní (len budúce časy).
List<(int, DateTime, String)> ticketReminderPlan(
  DateTime paidUntil,
  DateTime now, {
  Duration before = const Duration(minutes: 10),
}) {
  final soon = paidUntil.subtract(before);
  return [
    if (soon.isAfter(now))
      (
        1,
        soon,
        'Lístok končí o ${before.inMinutes} min – predĺž ho alebo choď k autu.',
      ),
    if (paidUntil.isAfter(now))
      (2, paidUntil, 'Parkovací lístok práve vypršal.'),
  ];
}
