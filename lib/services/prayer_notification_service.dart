import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class PrayerNotificationService {
  PrayerNotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const int _baseId = 41000;
  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
    'mudabbir_prayer_reminders',
    'تنبيهات الصلاة',
    channelDescription: 'تنبيهات دخول أوقات الصلاة',
    importance: Importance.high,
    priority: Priority.high,
    playSound: true,
  );

  static Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings);
    _initialized = true;
  }

  static Future<bool> requestPermission() async {
    await initialize();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  static Future<void> cancelPrayerReminders() async {
    await initialize();
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (request.id >= _baseId && request.id < _baseId + 1000) {
        await _plugin.cancel(request.id);
      }
    }
  }

  /// Schedules rolling 30-day prayer reminders. Times must already be
  /// calculated for each local calendar day and local timezone.
  static Future<void> schedule({
    required List<MapEntry<String, DateTime>> prayerTimes,
    required int dayIndex,
  }) async {
    await initialize();
    for (var prayerIndex = 0; prayerIndex < prayerTimes.length; prayerIndex++) {
      final entry = prayerTimes[prayerIndex];
      final scheduled = tz.TZDateTime.from(entry.value, tz.local);
      if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) continue;
      await _plugin.zonedSchedule(
        _baseId + dayIndex * 10 + prayerIndex,
        'حان وقت صلاة ${entry.key}',
        'حيّ على الصلاة — مُدبّر',
        scheduled,
        const NotificationDetails(android: _androidDetails),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  static Future<int> pendingCount() async {
    await initialize();
    final pending = await _plugin.pendingNotificationRequests();
    return pending
        .where((request) => request.id >= _baseId && request.id < _baseId + 1000)
        .length;
  }
}
