import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:home_widget/home_widget.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PrayerCountdownCard extends StatefulWidget {
  const PrayerCountdownCard({super.key});

  @override
  State<PrayerCountdownCard> createState() => _PrayerCountdownCardState();
}

class _PrayerCountdownCardState extends State<PrayerCountdownCard> {
  static const labels = <String, String>{
    'Fajr': 'الفجر',
    'Dhuhr': 'الظهر',
    'Asr': 'العصر',
    'Maghrib': 'المغرب',
    'Isha': 'العشاء',
  };
  static const methods = <String, String>{
    '4': 'أم القرى',
    '3': 'رابطة العالم الإسلامي',
    '5': 'الهيئة المصرية',
    '2': 'ISNA',
  };
  static const _cacheKey = 'islamic.prayer.countdown.cache.v2';

  Map<String, dynamic>? timings;
  Object? tomorrowFajr;
  String method = '4';
  String? error;
  bool loading = false;
  Timer? ticker;
  String _dayKey = _dateKey(DateTime.now());

  static String _dateKey(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  static String _clock(Object? value) =>
      (value ?? '').toString().split(' ').first.trim();

  static DateTime? _at(DateTime day, Object? value) {
    final parts = _clock(value).split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      setState(() => method = prefs.getString('islamic.prayer.method') ?? '4');
      load();
    });
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final today = _dateKey(DateTime.now());
      if (today != _dayKey) {
        _dayKey = today;
        load();
      } else {
        setState(() {});
      }
    });
  }

  Future<Map<String, dynamic>> _fetchDay(
    DateTime day,
    double latitude,
    double longitude,
  ) async {
    final uri = Uri.https(
      'api.aladhan.com',
      '/v1/timings/${day.day}-${day.month}-${day.year}',
      {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
        'method': method,
      },
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 20));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200 || body['code'] != 200) {
      throw Exception('تعذر جلب مواقيت الصلاة.');
    }
    return Map<String, dynamic>.from(body['data']['timings'] as Map);
  }

  Future<void> _restoreCache() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_cacheKey);
    if (encoded == null) return;
    final decoded = jsonDecode(encoded) as Map<String, dynamic>;
    if (decoded['date'] != _dateKey(DateTime.now()) || decoded['method'] != method) return;
    if (mounted) {
      setState(() {
        timings = Map<String, dynamic>.from(decoded['timings'] as Map);
        tomorrowFajr = decoded['tomorrowFajr'];
        method = (decoded['method'] as String?) ?? method;
        error = 'تعذر تحديث الإنترنت؛ نعرض آخر مواقيت محفوظة.';
      });
    }
  }

  Future<void> load() async {
    if (loading) return;
    if (mounted) setState(() => loading = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('اسمح بالموقع لتحديث مواقيت الصلاة.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final now = DateTime.now();
      final today = await _fetchDay(now, position.latitude, position.longitude);
      final nextPrayer = _nextPrayer(today, now);
      Map<String, dynamic>? tomorrow;
      if (nextPrayer == null) {
        tomorrow = await _fetchDay(
          now.add(const Duration(days: 1)),
          position.latitude,
          position.longitude,
        );
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey,
        jsonEncode({
          'timings': today,
          'tomorrowFajr': tomorrow?['Fajr'],
          'method': method,
          'latitude': position.latitude,
          'longitude': position.longitude,
          'date': _dateKey(now),
          'savedAt': DateTime.now().toIso8601String(),
        }),
      );
      if (!mounted) return;
      setState(() {
        timings = today;
        tomorrowFajr = tomorrow?['Fajr'];
        error = null;
      });
      await _publishWidget(today, tomorrow?['Fajr'], now);
    } catch (e) {
      try {
        await _restoreCache();
        if (timings == null && mounted) setState(() => error = e.toString());
      } catch (_) {
        if (mounted) setState(() => error = e.toString());
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  DateTime? _nextPrayer(Map<String, dynamic> values, DateTime now) {
    DateTime? next;
    for (final key in labels.keys) {
      final candidate = _at(now, values[key]);
      if (candidate != null &&
          candidate.isAfter(now) &&
          (next == null || candidate.isBefore(next))) {
        next = candidate;
      }
    }
    return next;
  }

  Future<void> _publishWidget(
    Map<String, dynamic> values,
    Object? nextDayFajr,
    DateTime now,
  ) async {
    final next = _nextPrayer(values, now);
    final at = next ?? _at(now.add(const Duration(days: 1)), nextDayFajr);
    final name = next == null
        ? 'الفجر'
        : labels.entries
            .firstWhere((entry) => _at(now, values[entry.key]) == next)
            .value;
    await HomeWidget.saveWidgetData<String>('prayer_widget_timings', jsonEncode(values));
    await HomeWidget.saveWidgetData<String>('prayer_widget_tomorrow_fajr', _clock(nextDayFajr));
    await HomeWidget.saveWidgetData<String>('prayer_widget_title', 'الصلاة القادمة');
    await HomeWidget.saveWidgetData<String>('prayer_widget_name', name);
    await HomeWidget.saveWidgetData<String>(
      'prayer_widget_time',
      at == null
          ? '--:--'
          : '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}',
    );
    await HomeWidget.saveWidgetData<String>(
      'prayer_widget_date',
      '${at?.day ?? now.day}/${at?.month ?? now.month}/${at?.year ?? now.year}',
    );
    await HomeWidget.updateWidget(name: 'PrayerTimesWidgetProvider');
  }

  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    DateTime? nextAt;
    String nextName = '';
    if (timings != null) {
      nextAt = _nextPrayer(timings!, now);
      if (nextAt != null) {
        nextName = labels.entries
            .firstWhere((entry) => _at(now, timings![entry.key]) == nextAt)
            .value;
      } else {
        nextAt = _at(now.add(const Duration(days: 1)), tomorrowFajr) ??
            _at(now.add(const Duration(days: 1)), timings!['Fajr']);
        nextName = 'الفجر';
      }
    }
    final remaining = nextAt?.difference(now);
    final countdown = remaining == null
        ? '--:--:--'
        : '${remaining.inHours.toString().padLeft(2, '0')}:'
            '${(remaining.inMinutes % 60).toString().padLeft(2, '0')}:'
            '${(remaining.inSeconds % 60).toString().padLeft(2, '0')}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('الصلاة القادمة', style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButtonFormField<String>(
              value: method,
              decoration: const InputDecoration(labelText: 'طريقة الحساب'),
              items: methods.entries
                  .map((entry) => DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ))
                  .toList(),
              onChanged: loading
                  ? null
                  : (value) async {
                      if (value == null) return;
                      setState(() => method = value);
                      await (await SharedPreferences.getInstance())
                          .setString('islamic.prayer.method', value);
                      await load();
                    },
            ),
            if (loading) const LinearProgressIndicator(),
            if (error != null) Text(error!),
            Text(
              nextName.isEmpty ? 'حدد موقعك لعرض الصلاة القادمة' : nextName,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(countdown, textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium),
            Text(
              nextAt == null
                  ? ''
                  : '${nextAt.hour.toString().padLeft(2, '0')}:${nextAt.minute.toString().padLeft(2, '0')}',
              textAlign: TextAlign.center,
            ),
            TextButton.icon(
              onPressed: loading ? null : load,
              icon: const Icon(Icons.refresh),
              label: const Text('تحديث المواقيت'),
            ),
          ],
        ),
      ),
    );
  }
}
