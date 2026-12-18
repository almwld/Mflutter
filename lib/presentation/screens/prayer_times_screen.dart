import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../services/hijri_service.dart';

enum PrayerMethod {
  muslimWorldLeague('رابطة العالم الإسلامي', 18.0, 17.0, null),
  egypt('الهيئة المصرية', 19.5, 17.5, null),
  karachi('جامعة العلوم الإسلامية - كراتشي', 18.0, 18.0, null),
  ummAlQura('أم القرى', 18.5, null, 90),
  isna('أمريكا الشمالية', 15.0, 15.0, null);

  const PrayerMethod(this.label, this.fajrAngle, this.ishaAngle, this.ishaMinutes);
  final String label;
  final double fajrAngle;
  final double? ishaAngle;
  final int? ishaMinutes;
}

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  Position? _position;
  Map<String, DateTime>? _times;
  PrayerMethod _method = PrayerMethod.muslimWorldLeague;
  String? _locationError;
  bool _loading = false;
  DateTime _now = DateTime.now();
  Timer? _clock;

  static const _prayers = <String>['الفجر', 'الشروق', 'الظهر', 'العصر', 'المغرب', 'العشاء'];

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
    });
    _locate();
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() { _loading = true; _locationError = null; });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('فعّل خدمة الموقع في الهاتف ثم أعد المحاولة.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('يلزم السماح للتطبيق بالوصول إلى الموقع لحساب المواقيت.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
      );
      if (!mounted) return;
      setState(() { _position = position; _times = _calculate(position.latitude, position.longitude, DateTime.now(), _method); });
    } catch (error) {
      if (!mounted) return;
      setState(() => _locationError = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  double _radians(double value) => value * math.pi / 180.0;
  double _degrees(double value) => value * 180.0 / math.pi;
  double _normalize(double value, double max) => (value % max + max) % max;

  double _julian(DateTime date) {
    final y = date.year;
    final m = date.month;
    final a = (14 - m) ~/ 12;
    final yy = y + 4800 - a;
    final mm = m + 12 * a - 3;
    return date.day + ((153 * mm + 2) ~/ 5) + 365 * yy + yy ~/ 4 -
        yy ~/ 100 + yy ~/ 400 - 32045 - 0.5;
  }

  Map<String, DateTime> _calculate(double latitude, double longitude, DateTime date, PrayerMethod method) {
    final jd = _julian(date);
    final d = jd - 2451545.0;
    final g = _radians(_normalize(357.529 + 0.98560028 * d, 360));
    final q = _normalize(280.459 + 0.98564736 * d, 360);
    final l = _radians(_normalize(q + 1.915 * math.sin(g) + 0.020 * math.sin(2 * g), 360));
    final e = _radians(23.439 - 0.00000036 * d);
    final decl = math.asin(math.sin(e) * math.sin(l));
    final ra = _normalize(_degrees(math.atan2(math.cos(e) * math.sin(l), math.cos(l))) / 15, 24);
    final eqt = q / 15 - ra;
    final noon = 12 + date.timeZoneOffset.inMinutes / 60 - longitude / 15 - eqt;

    double hourAngle(double angle) {
      final lat = _radians(latitude);
      final alt = _radians(angle);
      final cosine = (math.sin(alt) - math.sin(lat) * math.sin(decl)) /
          (math.cos(lat) * math.cos(decl));
      if (cosine < -1 || cosine > 1) return double.nan;
      return _degrees(math.acos(cosine)) / 15;
    }

    final sunrise = noon - hourAngle(-0.833);
    final sunset = noon + hourAngle(-0.833);
    final fajr = noon - hourAngle(-method.fajrAngle);
    final isha = method.ishaMinutes != null
        ? sunset + method.ishaMinutes! / 60
        : noon + hourAngle(-method.ishaAngle!);
    final asrFactor = 1.0;
    final asrAltitude = _degrees(math.atan(1 / (asrFactor + math.tan((_radians(latitude) - decl).abs()))));
    final asr = noon + hourAngle(asrAltitude);
    final values = <String, double>{
      'الفجر': fajr,
      'الشروق': sunrise,
      'الظهر': noon,
      'العصر': asr,
      'المغرب': sunset,
      'العشاء': isha,
    };
    final midnight = DateTime(date.year, date.month, date.day);
    return values.map((name, hour) {
      final safeHour = hour.isFinite ? hour : noon;
      final minutes = (safeHour * 60).round();
      return MapEntry(name, midnight.add(Duration(minutes: minutes)));
    });
  }

  String _format(DateTime value) {
    final h = value.hour % 12 == 0 ? 12 : value.hour % 12;
    return '${h.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')} ${value.hour < 12 ? 'ص' : 'م'}';
  }

  MapEntry<String, DateTime>? get _nextPrayer {
    if (_times == null) return null;
    for (final name in _prayers.where((p) => p != 'الشروق')) {
      final time = _times![name]!;
      if (time.isAfter(_now)) return MapEntry(name, time);
    }
    final tomorrow = _now.add(const Duration(days: 1));
    final next = _calculate(_position!.latitude, _position!.longitude, tomorrow, _method);
    return MapEntry('الفجر', next['الفجر']!);
  }

  String _countdown(Duration value) {
    final hours = value.inHours.toString().padLeft(2, '0');
    final minutes = (value.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final next = _nextPrayer;
    final hijri = HijriService.getCurrentHijriDate();
    return Scaffold(
      appBar: AppBar(
        title: const Text('مواقيت الصلاة'),
        actions: [IconButton(onPressed: _locate, tooltip: 'تحديث الموقع', icon: const Icon(Icons.my_location))],
      ),
      body: RefreshIndicator(
        onRefresh: _locate,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(hijri, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text('${_now.year}/${_now.month.toString().padLeft(2, '0')}/${_now.day.toString().padLeft(2, '0')}', textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  if (_loading) const Center(child: CircularProgressIndicator()),
                  if (_locationError != null) ...[
                    Text(_locationError!, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(onPressed: _locate, icon: const Icon(Icons.location_searching), label: const Text('تحديد موقعي تلقائياً')),
                  ],
                  if (_position != null) Text('الموقع: ${_position!.latitude.toStringAsFixed(3)}, ${_position!.longitude.toStringAsFixed(3)}', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PrayerMethod>(
              value: _method,
              decoration: const InputDecoration(labelText: 'طريقة حساب المواقيت', border: OutlineInputBorder()),
              items: PrayerMethod.values.map((m) => DropdownMenuItem(value: m, child: Text(m.label))).toList(),
              onChanged: (method) {
                if (method == null) return;
                setState(() {
                  _method = method;
                  if (_position != null) _times = _calculate(_position!.latitude, _position!.longitude, _now, method);
                });
              },
            ),
            const SizedBox(height: 14),
            if (next != null)
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(children: [
                    Text('الصلاة القادمة: ${next.key}', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(_format(next.value), style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 6),
                    Text('متبقي ${_countdown(next.value.difference(_now))}', style: Theme.of(context).textTheme.titleMedium),
                  ]),
                ),
              ),
            const SizedBox(height: 8),
            ..._prayers.map((name) {
              final time = _times?[name];
              return Card(
                child: ListTile(
                  leading: Icon(name == 'الشروق' ? Icons.wb_sunny_outlined : Icons.mosque_outlined),
                  title: Text(name),
                  trailing: Text(time == null ? '--:--' : _format(time), style: Theme.of(context).textTheme.titleMedium),
                ),
              );
            }),
            const SizedBox(height: 12),
            Text('الحساب تقريبي فلكياً وفق الطريقة المختارة. قد تختلف المواقيت الرسمية دقائق بحسب تقويم الجهة المحلية وارتفاع الموقع والاحتياطات المعتمدة.', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            const Text('تنبيهات الأذان والإقامة غير مفعّلة في هذه المرحلة؛ لن يعرض التطبيق أنها مفعّلة قبل إضافة جدولة الإشعارات والصوت والأذونات اللازمة.'),
          ],
        ),
      ),
    );
  }
}
