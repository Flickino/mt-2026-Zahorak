import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../state/daily_goal.dart';

/// Denné pripomienky tréningu cez lokálne notifikácie.
///
/// Časy sa plánujú ako absolútne okamihy v UTC na 7 dní dopredu (každý deň
/// zvlášť), takže prechod na letný čas ich neposunie. Nepresný alarm – systém
/// ho môže pri šetrení batérie o chvíľu posunúť, pri pripomienke to nevadí.
class ReminderNotifications implements DailyReminder {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _firstId = 100;
  static const _maxCount = 7;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'daily_reminder',
      'Pripomienka tréningu',
      channelDescription: 'Denná pripomienka, kým nesplníš cieľ klikov',
    ),
  );

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> schedule(List<DateTime> times, String body) async {
    await cancel();
    for (final (i, at) in times.take(_maxCount).indexed) {
      await _plugin.zonedSchedule(
        id: _firstId + i,
        title: 'STC – čas na kliky',
        body: body,
        scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  @override
  Future<void> cancel() async {
    await _init();
    for (var i = 0; i < _maxCount; i++) {
      await _plugin.cancel(id: _firstId + i);
    }
  }
}
