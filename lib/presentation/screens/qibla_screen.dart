import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  static const double _kaabaLat = 21.422487;
  static const double _kaabaLon = 39.826206;
  Position? _position;
  String? _error;
  bool _loading = false;
  double? _bearing;
  double? _distance;

  double _rad(double v) => v * math.pi / 180;
  double _deg(double v) => v * 180 / math.pi;

  void _calculate(Position p) {
    final lat1 = _rad(p.latitude);
    final lat2 = _rad(_kaabaLat);
    final dLon = _rad(_kaabaLon - p.longitude);
    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    final bearing = (_deg(math.atan2(y, x)) + 360) % 360;
    const earthRadius = 6371.0;
    final dLat = lat2 - lat1;
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLon / 2), 2);
    final distance = 2 * earthRadius * math.asin(math.sqrt(a));
    setState(() {
      _position = p;
      _bearing = bearing;
      _distance = distance;
    });
  }

  Future<void> _locate() async {
    setState(() { _loading = true; _error = null; });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('فعّل خدمة الموقع في إعدادات الهاتف.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('اسمح للتطبيق بالوصول إلى الموقع لحساب اتجاه القبلة.');
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (mounted) _calculate(p);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _direction(double degrees) {
    const names = ['شمال', 'شمال شرق', 'شرق', 'جنوب شرق', 'جنوب', 'جنوب غرب', 'غرب', 'شمال غرب'];
    return names[((degrees + 22.5) ~/ 45) % 8];
  }

  @override
  void initState() {
    super.initState();
    _locate();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('اتجاه القبلة')),
      body: RefreshIndicator(
        onRefresh: _locate,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(children: [
                  const Icon(Icons.explore_outlined, size: 72),
                  const SizedBox(height: 14),
                  Text(_bearing == null ? 'حدد موقعك لمعرفة اتجاه القبلة' : 'اتجه نحو الكعبة المشرفة', style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
                  if (_bearing != null) ...[
                    const SizedBox(height: 16),
                    Text('${_bearing!.toStringAsFixed(1)}°', style: theme.textTheme.displayMedium),
                    Text(_direction(_bearing!), style: theme.textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Text('المسافة المباشرة إلى المسجد الحرام: ${_distance!.toStringAsFixed(1)} كم'),
                  ],
                  if (_position != null) ...[
                    const SizedBox(height: 8),
                    Text('الموقع: ${_position!.latitude.toStringAsFixed(4)}, ${_position!.longitude.toStringAsFixed(4)}', style: theme.textTheme.bodySmall),
                  ],
                  if (_loading) const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()),
                  if (_error != null) Padding(padding: const EdgeInsets.all(12), child: Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: theme.colorScheme.error))),
                  const SizedBox(height: 12),
                  FilledButton.icon(onPressed: _locate, icon: const Icon(Icons.my_location), label: const Text('تحديث موقعي')),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            const Text('يعرض هذا الإصدار زاوية القبلة محسوبة من الشمال الجغرافي والمسافة الجغرافية إلى الكعبة. لا يستخدم مستشعر البوصلة لتوجيه سهم حي، كما أن دليل أقرب المساجد يحتاج إلى خدمة خرائط وأماكن ولم يُفعّل بعد.'),
          ],
        ),
      ),
    );
  }
}
