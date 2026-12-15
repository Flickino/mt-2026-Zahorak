import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../state/ticket_reminder.dart';

/// Pripomienky lístka cez lokálne notifikácie.
///
/// Čas plánujeme v UTC – je to absolútny okamih, časová zóna telefónu
/// (a prechod na letný čas) ho neovplyvní. Presné alarmy potrebujú na
/// Androide 14+ povolenie „Budíky a pripomenutia“; bez neho plánujeme
/// nepresné, ktoré systém môže posunúť až o hodinu (overené na telefóne:
/// okno +1 h) – appka to používateľovi povie a ponúkne povolenie.
class NotificationTicketReminder implements TicketReminder {
  NotificationTicketReminder();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'ticket',
      'Parkovací lístok',
      channelDescription: 'Pripomienky pred vypršaním parkovacieho lístka',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<bool> _init() async {
    if (_ready) return true;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    _ready = true;
    return true;
  }

  @override
  Future<void> schedule(DateTime paidUntil, {required DateTime now}) async {
    await _init();
    await _android?.requestNotificationsPermission();
    await cancel();
    final mode = await canBeExact()
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final (id, at, body) in ticketReminderPlan(paidUntil, now)) {
      await _plugin.zonedSchedule(
        id: id,
        title: 'Zaparkoval som tu',
        body: body,
        scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: mode,
      );
    }
  }

  @override
  Future<bool> canBeExact() async {
    await _init();
    final android = _android;
    if (android == null) return true; // iOS plánuje presne
    return await android.canScheduleExactNotifications() ?? false;
  }

  @override
  Future<void> requestExact() async {
    await _init();
    await _android?.requestExactAlarmsPermission();
  }

  @override
  Future<void> cancel() async {
    await _init();
    await _plugin.cancel(id: 1);
    await _plugin.cancel(id: 2);
  }
}
