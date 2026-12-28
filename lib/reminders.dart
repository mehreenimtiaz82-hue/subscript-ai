import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'screens/dashboard.dart';
import 'subscription.dart';

final _plugin = FlutterLocalNotificationsPlugin();
Future<void>? _ready;
const _details = NotificationDetails(
    android: AndroidNotificationDetails('renewals', 'Renewal reminders'));

Future<void> _init() => _ready ??= () async {
      tzdata.initializeTimeZones();
      await _plugin.initialize(
          settings: const InitializationSettings(
              android: AndroidInitializationSettings('@mipmap/ic_launcher')));
    }();

Future<bool> askPermission() async {
  await _init();
  return await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission() ??
      false;
}

Future<void> _schedule(int id, String body, DateTime when) =>
    _plugin.zonedSchedule(
        id: id,
        title: 'Subscript AI',
        body: body,
        scheduledDate: tz.TZDateTime.from(when, tz.local),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle);

Future<void> testReminder() async {
  await _init();
  await _schedule(
      9999, 'Test reminder', DateTime.now().add(const Duration(minutes: 1)));
}

/// Reschedules reminders (9:00, three days before) whenever records change.
StreamSubscription<Object> startReminders(String uid) {
  var queue = Future<void>.value();
  return subsOf(uid).snapshots().listen((snap) {
    queue = queue.then((_) async {
      await _init();
      await _plugin.cancelAll();
      final now = DateTime.now();
      var id = 0;
      for (final doc in snap.docs) {
        final s = doc.data();
        if (s['status'] != 'Active') continue;
        for (var i = 0; i < 4; i++) {
          final month = DateTime(now.year, now.month + i);
          final day = dueDay(s['renewal'].toDate(), s['cycle'], month);
          if (day == null) continue;
          final when = DateTime(month.year, month.month, day - 3, 9);
          if (when.isAfter(now) && id < 400) {
            await _schedule(id++, '${s['name']} renews in 3 days', when);
          }
        }
      }
    }).catchError((_) {});
  }, onError: (_) {});
}

Future<void> stopReminders(StreamSubscription<Object> sub) async {
  await sub.cancel();
  await _init();
  await _plugin.cancelAll();
}
