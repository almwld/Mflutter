import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class _Mosque {
  const _Mosque({required this.id, required this.name, required this.latitude, required this.longitude, required this.distanceMeters});
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final double distanceMeters;
}

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  static const double _kaabaLat = 21.422487;
  static const double _kaabaLon = 39.826206;
  static const String _calibrationKey = 'qibla.compass.offset.v1';

  Position? _position;
  String? _error;
  String? _sensorError;
  String? _mosqueError;
  bool _loading = false;
  bool _mosquesLoading = false;
  double? _bearing;
  double? _distance;
  double? _heading;
  double? _fieldStrength;
  double _calibrationOffset = 0;
  List<_Mosque> _mosques = [];
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  StreamSubscription<MagnetometerEvent>? _magnetometerSubscription;
  AccelerometerEvent? _gravity;
  MagnetometerEvent? _magnetic;
  DateTime _lastHeadingUpdate = DateTime.fromMillisecondsSinceEpoch(0);

  double _rad(double v) => v * math.pi / 180;
  double _deg(double v) => v * 180 / math.pi;
  double _wrap(double v) => (v % 360 + 360) % 360;

  double _distanceBetween(double lat1, double lon1, double lat2, double lon2) {
    const radius = 6371000.0;
    final dLat = _rad(lat2 - lat1);
    final dLon = _rad(lon2 - lon1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(lat1)) * math.cos(_rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
    return 2 * radius * math.asin(math.sqrt(a));
  }

  void _calculate(Position p) {
    final lat1 = _rad(p.latitude);
    final lat2 = _rad(_kaabaLat);
    final dLon = _rad(_kaabaLon - p.longitude);
    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    final bearing = _wrap(_deg(math.atan2(y, x)));
    final distance = _distanceBetween(p.latitude, p.longitude, _kaabaLat, _kaabaLon) / 1000;
    setState(() { _position = p; _bearing = bearing; _distance = distance; });
  }

  Future<void> _locate() async {
    setState(() { _loading = true; _error = null; });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw Exception('فعّل خدمة الموقع في إعدادات الهاتف.');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('اسمح للتطبيق بالوصول إلى الموقع لحساب القبلة والمساجد القريبة.');
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;
      _calculate(p);
      await _loadNearbyMosques(p);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startCompass() {
    _accelerometerSubscription = accelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen((event) { _gravity = event; _updateHeading(); },
      onError: (Object e) { if (mounted) setState(() => _sensorError = 'مستشعر التسارع غير متاح: $e'); });
    _magnetometerSubscription = magnetometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen((event) { _magnetic = event; _updateHeading(); },
      onError: (Object e) { if (mounted) setState(() => _sensorError = 'مستشعر المجال المغناطيسي غير متاح: $e'); });
  }

  void _updateHeading() {
    final g = _gravity;
    final m = _magnetic;
    if (g == null || m == null) return;
    final gl = math.sqrt(g.x * g.x + g.y * g.y + g.z * g.z);
    final field = math.sqrt(m.x * m.x + m.y * m.y + m.z * m.z);
    if (gl < 1 || field < 1) return;
    final ax = g.x / gl, ay = g.y / gl, az = g.z / gl;
    // Tilt-compensated geomagnetic rotation matrix (device held screen-up).
    var hx = m.y * az - m.z * ay;
    var hy = m.z * ax - m.x * az;
    var hz = m.x * ay - m.y * ax;
    final hl = math.sqrt(hx * hx + hy * hy + hz * hz);
    if (hl < 0.1) return;
    hx /= hl; hy /= hl; hz /= hl;
    final northY = az * hx - ax * hz;
    final azimuth = _wrap(_deg(math.atan2(hy, northY)));
    if (!azimuth.isFinite) return;
    final now = DateTime.now();
    if (now.difference(_lastHeadingUpdate).inMilliseconds < 70) return;
    _lastHeadingUpdate = now;
    if (mounted) setState(() { _heading = azimuth; _fieldStrength = field; });
  }

  Future<void> _loadCalibration() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _calibrationOffset = prefs.getDouble(_calibrationKey) ?? 0);
  }

  Future<void> _setCalibration(double value) async {
    final v = value.clamp(-30.0, 30.0).toDouble();
    setState(() => _calibrationOffset = v);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_calibrationKey, v);
  }

  Future<void> _loadNearbyMosques(Position p) async {
    setState(() { _mosquesLoading = true; _mosqueError = null; });
    try {
      final lat = p.latitude.toStringAsFixed(6);
      final lon = p.longitude.toStringAsFixed(6);
      const radius = 5000;
      final query = '''
[out:json][timeout:25];
(
  nwr["amenity"="mosque"](around:$radius,$lat,$lon);
  nwr["building"="mosque"](around:$radius,$lat,$lon);
  nwr["amenity"="place_of_worship"]["religion"="muslim"](around:$radius,$lat,$lon);
);
out center tags;
''';
      final response = await http.post(
        Uri.parse('https://overpass-api.de/api/interpreter'),
        headers: const {
          'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
          'User-Agent': 'MudabbirAlAsrar/2.0',
        },
        body: {'data': query},
      ).timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw Exception('خدمة بيانات المساجد غير متاحة حالياً (HTTP ${response.statusCode}).');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final elements = data['elements'] as List<dynamic>? ?? [];
      final unique = <String, _Mosque>{};
      for (final item in elements) {
        if (item is! Map<String, dynamic>) continue;
        final tags = item['tags'] as Map<String, dynamic>? ?? {};
        final center = item['center'] as Map<String, dynamic>? ?? {};
        final latValue = item['lat'] ?? center['lat'];
        final lonValue = item['lon'] ?? center['lon'];
        if (latValue is! num || lonValue is! num) continue;
        final ml = latValue.toDouble(), mn = lonValue.toDouble();
        final id = '${item['type'] ?? 'osm'}-${item['id'] ?? '$ml-$mn'}';
        final name = (tags['name:ar'] ?? tags['name'] ?? tags['name:en'] ?? 'مسجد قريب').toString();
        unique[id] = _Mosque(
          id: id, name: name, latitude: ml, longitude: mn,
          distanceMeters: _distanceBetween(p.latitude, p.longitude, ml, mn),
        );
      }
      final sorted = unique.values.toList()..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
      if (mounted) setState(() => _mosques = sorted);
    } catch (e) {
      if (mounted) setState(() => _mosqueError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _mosquesLoading = false);
    }
  }

  Future<void> _openMosque(_Mosque mosque) async {
    final uri = Uri.parse(
      'https://www.openstreetmap.org/?mlat=${mosque.latitude}&mlon=${mosque.longitude}#map=18/${mosque.latitude}/${mosque.longitude}',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر فتح موقع المسجد في الخرائط.')));
    }
  }

  String _direction(double degrees) {
    const names = ['شمال', 'شمال شرق', 'شرق', 'جنوب شرق', 'جنوب', 'جنوب غرب', 'غرب', 'شمال غرب'];
    return names[((degrees + 22.5) ~/ 45) % 8];
  }

  String _distanceLabel(double meters) => meters >= 1000
      ? '${(meters / 1000).toStringAsFixed(2)} كم'
      : '${meters.round()} م';

  @override
  void initState() {
    super.initState();
    _loadCalibration();
    _startCompass();
    _locate();
  }

  @override
  void dispose() {
    _accelerometerSubscription?.cancel();
    _magnetometerSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final heading = _heading == null ? null : _wrap(_heading! + _calibrationOffset);
    final relative = heading == null || _bearing == null ? null : _wrap(_bearing! - heading);
    final field = _fieldStrength;
    final fieldStatus = field == null
        ? 'بانتظار قراءة المجال المغناطيسي'
        : field < 20 || field > 70
            ? 'قد يوجد تشويش مغناطيسي؛ أبعد الهاتف عن المعادن والمغناطيس'
            : 'قراءة المجال المغناطيسي ضمن النطاق المعتاد';
    return Scaffold(
      appBar: AppBar(title: const Text('القبلة والمساجد القريبة')),
      body: RefreshIndicator(
        onRefresh: _locate,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                Text('البوصلة الحية', style: theme.textTheme.titleLarge),
                const SizedBox(height: 10),
                SizedBox(width: 250, height: 250, child: Stack(alignment: Alignment.center, children: [
                  Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: theme.colorScheme.outlineVariant, width: 2))),
                  Positioned(top: 8, child: Text('شمال', style: theme.textTheme.labelLarge)),
                  if (relative != null)
                    Transform.rotate(angle: _rad(relative), child: Icon(Icons.navigation, size: 150, color: theme.colorScheme.primary))
                  else
                    Icon(Icons.explore_outlined, size: 110, color: theme.colorScheme.outline),
                  Positioned(bottom: 8, child: Text('اتجاه القبلة', style: theme.textTheme.labelMedium)),
                ])),
                if (heading != null) ...[
                  Text('اتجاه الهاتف: ${heading.toStringAsFixed(0)}°', style: theme.textTheme.titleMedium),
                  Text('اتجاه القبلة بالنسبة للهاتف: ${relative!.toStringAsFixed(0)}°'),
                ] else
                  const Text('أبقِ الهاتف أفقياً والشاشة إلى الأعلى لتفعيل البوصلة.'),
                if (_bearing != null) Text('زاوية القبلة من الشمال: ${_bearing!.toStringAsFixed(1)}° — ${_direction(_bearing!)}'),
                if (_distance != null) Text('المسافة إلى الكعبة: ${_distance!.toStringAsFixed(1)} كم'),
                if (_sensorError != null) Text(_sensorError!, style: TextStyle(color: theme.colorScheme.error)),
                const SizedBox(height: 8),
                Text(fieldStatus, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
                if (field != null) Text('شدة المجال: ${field.toStringAsFixed(1)} µT', style: theme.textTheme.bodySmall),
                if (_error != null) Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                if (_loading) const Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()),
                FilledButton.icon(onPressed: _loading ? null : _locate, icon: const Icon(Icons.my_location), label: const Text('تحديث الموقع والمساجد')),
              ]),
            )),
            Card(child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.tune),
                  const SizedBox(width: 8),
                  Text('معايرة البوصلة', style: theme.textTheme.titleMedium),
                  const Spacer(),
                  TextButton(onPressed: () => _setCalibration(0), child: const Text('إعادة الضبط')),
                ]),
                const Text('حرّك الهاتف على شكل رقم 8 عدة مرات، ثم أبقه أفقياً. إذا بقي انحراف ثابت، صحّح القراءة يدوياً من شريط المعايرة.'),
                const SizedBox(height: 8),
                Text('تصحيح الاتجاه: ${_calibrationOffset.toStringAsFixed(0)}°'),
                Slider(value: _calibrationOffset, min: -30, max: 30, divisions: 60, label: '${_calibrationOffset.toStringAsFixed(0)}°', onChanged: _setCalibration),
              ]),
            )),
            Row(children: [
              Expanded(child: Text('المساجد القريبة ضمن 5 كم', style: theme.textTheme.titleLarge)),
              IconButton(onPressed: _position == null || _mosquesLoading ? null : () => _loadNearbyMosques(_position!), icon: const Icon(Icons.refresh)),
            ]),
            if (_mosquesLoading) const LinearProgressIndicator(),
            if (_mosqueError != null) Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(_mosqueError!, style: TextStyle(color: theme.colorScheme.error)),
            ),
            if (!_mosquesLoading && _mosqueError == null && _mosques.isEmpty)
              const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('لا توجد مساجد مسجلة في بيانات الخريطة ضمن النطاق. قد تكون بيانات المنطقة غير مكتملة.'))),
            ..._mosques.map((mosque) => Card(child: ListTile(
              leading: const Icon(Icons.mosque),
              title: Text(mosque.name),
              subtitle: Text('${_distanceLabel(mosque.distanceMeters)} منك'),
              trailing: const Icon(Icons.open_in_new),
              onTap: () => _openMosque(mosque),
            ))),
            const Padding(
              padding: EdgeInsets.only(top: 8, bottom: 20),
              child: Text('بيانات الخريطة © OpenStreetMap contributors، عبر Overpass API. قد لا تكون جميع المساجد مسجلة أو محدثة، والمسافة المعروضة خط مستقيم وليست مسافة طريق.', textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}
