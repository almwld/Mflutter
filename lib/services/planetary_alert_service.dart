import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class PlanetaryIngressAlert {
  final String title;
  final String body;
  final DateTime at;

  const PlanetaryIngressAlert({
    required this.title,
    required this.body,
    required this.at,
  });
}

class PlanetaryAlertService {
  PlanetaryAlertService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<bool> initializeAndRequestPermission() async {
    if (!_initialized) {
      tzdata.initializeTimeZones();
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      final initialized = await _plugin.initialize(settings);
      if (initialized != true) return false;
      _initialized = true;
    }

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final androidGranted = await android?.requestNotificationsPermission();
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    final iosGranted = await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    return androidGranted ?? iosGranted ?? true;
  }

  static Future<int> scheduleIngresses(
    List<PlanetaryIngressAlert> alerts,
  ) async {
    if (!_initialized) {
      final ready = await initializeAndRequestPermission();
      if (!ready) return 0;
    }
    await cancelIngresses();
    final ordered = alerts.where((a) => a.at.isAfter(DateTime.now()))
        .toList()
      ..sort((a, b) => a.at.compareTo(b.at));

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'planetary_ingress',
        'عبور الكواكب',
        channelDescription: 'تنبيهات انتقال الأجرام بين الأبراج الاستوائية',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    var scheduled = 0;
    for (var i = 0; i < ordered.length; i++) {
      final event = ordered[i];
      await _plugin.zonedSchedule(
        i + 4100,
        event.title,
        event.body,
        tz.TZDateTime.from(event.at.toUtc(), tz.UTC),
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      scheduled++;
    }
    return scheduled;
  }

  static Future<void> cancelIngresses() async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (request.id >= 4100 && request.id < 4200) {
        await _plugin.cancel(request.id);
      }
    }
  }
}
