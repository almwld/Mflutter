import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:astronomia/sidereal.dart' as sidereal;
import 'package:astronomia/nutation.dart' as nutation;
import 'package:astronomia/precess.dart' as precess;
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/celestial_body.dart';
import '../../services/astronomy_service.dart';
import '../../services/planetary_alert_service.dart';
import '../../services/nucleus_service.dart';
import '../../services/lunar_mansion_catalog.dart';
import '../../services/iau_constellation_boundaries.dart';
import '../../services/iau_constellation_regions.dart';

const _zodiac = <_Sign>[
  _Sign('الحمل', 'Aries', '♈', 'النار', 'المريخ', 'المبادرة والشجاعة والبدايات', 'اندفاع سريع؛ يفيده التمهّل ومراجعة الأولويات.'),
  _Sign('الثور', 'Taurus', '♉', 'التراب', 'الزهرة', 'الثبات والموارد والحواس', 'التشبث بالمألوف؛ المرونة تساعد على التغيير.'),
  _Sign('الجوزاء', 'Gemini', '♊', 'الهواء', 'عطارد', 'التواصل والتعلّم وتبادل الأفكار', 'تشتت الاهتمام؛ ترتيب المعلومات يعزز الوضوح.'),
  _Sign('السرطان', 'Cancer', '♋', 'الماء', 'القمر', 'البيت والرعاية والذاكرة', 'الحساسية الزائدة؛ الحدود الواضحة تحقق التوازن.'),
  _Sign('الأسد', 'Leo', '♌', 'النار', 'الشمس', 'الإبداع والتعبير والقيادة', 'الحاجة للتقدير؛ مشاركة الضوء مع الآخرين.'),
  _Sign('العذراء', 'Virgo', '♍', 'التراب', 'عطارد', 'التحليل والتنظيم والخدمة', 'المثالية والنقد؛ قبول التدرج مفيد.'),
  _Sign('الميزان', 'Libra', '♎', 'الهواء', 'الزهرة', 'العلاقات والعدل والانسجام', 'التردد؛ تحديد المعايير يسهل القرار.'),
  _Sign('العقرب', 'Scorpio', '♏', 'الماء', 'بلوتو/المريخ', 'التحول والبحث والعمق', 'الشك والسيطرة؛ الثقة والحوار يخففان التوتر.'),
  _Sign('القوس', 'Sagittarius', '♐', 'النار', 'المشتري', 'المعرفة والسفر والرؤية الواسعة', 'المبالغة؛ اختبار التفاصيل قبل التوسع.'),
  _Sign('الجدي', 'Capricorn', '♑', 'التراب', 'زحل', 'المسؤولية والبناء طويل المدى', 'الصرامة؛ الراحة والمرونة جزء من الإنجاز.'),
  _Sign('الدلو', 'Aquarius', '♒', 'الهواء', 'أورانوس/زحل', 'الابتكار والمجتمع والاستقلال', 'العناد الفكري؛ الإصغاء يفتح احتمالات جديدة.'),
  _Sign('الحوت', 'Pisces', '♓', 'الماء', 'نبتون/المشتري', 'الخيال والتعاطف والحدس', 'ضبابية الحدود؛ التحقق العملي يحمي القرارات.'),
];

const _chaldean = <String>['زحل', 'المشتري', 'المريخ', 'الشمس', 'الزهرة', 'عطارد', 'القمر'];
const _houseTopics = <String>[
  'الذات والمظهر', 'الموارد والقيم', 'التواصل والتعلم', 'البيت والجذور',
  'الإبداع والهوايات', 'العمل اليومي والعافية', 'الشراكات', 'المشاركة والتحول',
  'السفر والمعرفة', 'المهنة والسمعة', 'الأصدقاء والمجتمع', 'العزلة والتأمل',
];
const _planetNames = <String, String>{
  'sun': 'الشمس', 'moon': 'القمر', 'mercury': 'عطارد',
  'venus': 'الزهرة', 'mars': 'المريخ', 'jupiter': 'المشتري', 'saturn': 'زحل',
};

class ZodiacObservatoryScreen extends StatefulWidget {
  const ZodiacObservatoryScreen({super.key});

  @override
  State<ZodiacObservatoryScreen> createState() => _ZodiacObservatoryScreenState();
}

class _ZodiacObservatoryScreenState extends State<ZodiacObservatoryScreen> {
  static const _bg = Color(0xFF07101F);
  static const _gold = Color(0xFFE7C985);
  DateTime _time = DateTime.now();
  double _latitude = 15.3694;
  double _longitude = 44.1910;
  bool _locating = false;
  bool _alertsEnabled = false;
  bool _schedulingAlerts = false;
  int _scheduledAlertCount = 0;
  List<PlanetaryIngressAlert> _upcomingIngresses = const [];
  final TextEditingController _assistantController = TextEditingController(
    text: 'اشرح مواقع الكواكب والعبور والاتصالات الحالية بلغة عربية واضحة.',
  );
  bool _assistantBusy = false;
  String? _assistantAnswer;
  int _tab = 0;
  int _selectedSign = 0;
  int _houseSystem = 0;
  Timer? _ticker;
  Timer? _simulationTimer;
  double _simulationOffsetHours = 0;
  double _simulationSpeedHoursPerSecond = 1;
  String? _lastTransition;
  List<CelestialBody> _bodies = const [];
  final Map<String, List<double>> _trajectoryHistory = <String, List<double>>{};
  String? _selectedSkyBodyId;
  String? _selectedConstellation;
  final TransformationController _skyTransformationController = TransformationController();
  bool _showIauBoundaries = true;
  bool _showConstellationFigures = true;
  bool _showStarLabels = true;
  bool _showMansionAnchors = true;
  DateTime? _moonTrackEpochDay;
  DateTime? _lastSkyTrackBuildAt;
  List<CelestialBody> _moonTrackBodies = const [];
  List<int?> _moonTrackMansionIndices = const [];
  Map<String, List<CelestialBody>> _skyTrajectoryBodies = const {};
  DateTime? _timelineCacheDay;
  double? _timelineCacheLatitude;
  double? _timelineCacheLongitude;
  List<_ObservatoryTimelineEvent> _timelineCache = const [];
  int _timelineCacheIngressCount = -1;


  @override
  void initState() {
    super.initState();
    _recalculate();
    _restoreIngressAlerts();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final events = _findUpcomingIngresses(DateTime.now());
      if (mounted) setState(() => _upcomingIngresses = events);
    });
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      final previous = _time;
      final next = DateTime.now().add(Duration(minutes: (_simulationOffsetHours * 60).round()));
      setState(() {
        _time = next;
        _recalculate();
      });
      _announceTransitions(previous, next);
      _announceLunarMansionTransition(previous, next);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _simulationTimer?.cancel();
    _assistantController.dispose();
    _skyTransformationController.dispose();
    super.dispose();
  }

  void _recalculate() {
    _bodies = AstronomyService.calculate(
      utc: _time.toUtc(), latitude: _latitude, longitude: _longitude,
    );
    for (final body in _bodies.where((body) => body.kind == CelestialKind.planet || body.kind == CelestialKind.sun || body.kind == CelestialKind.moon)) {
      final samples = _trajectoryHistory.putIfAbsent(body.id, () => <double>[]);
      final longitude = (_eclipticLongitude(body, _time) * 180 / math.pi + 360) % 360;
      if (samples.isEmpty || (samples.last - longitude).abs() > .00001) {
        samples.add(longitude);
        if (samples.length > 48) samples.removeAt(0);
      }
    }
    final epochDay = DateTime.utc(_time.year, _time.month, _time.day);
    final wallNow = DateTime.now();
    final refreshSkyTracks = _moonTrackEpochDay != epochDay &&
      (_lastSkyTrackBuildAt == null || wallNow.difference(_lastSkyTrackBuildAt!) >= const Duration(seconds: 30) || _moonTrackBodies.isEmpty);
    if (refreshSkyTracks) {
      _moonTrackEpochDay = epochDay;
      _lastSkyTrackBuildAt = wallNow;
      final track = <CelestialBody>[];
      final mansionIndices = <int?>[];
      final skyTracks = <String, List<CelestialBody>>{};
      for (var day = -7; day <= 7; day++) {
        final sampleTime = epochDay.add(Duration(days: day, hours: 12));
        final sampleBodies = AstronomyService.calculate(
          utc: sampleTime, latitude: _latitude, longitude: _longitude,
        );
        final moon = sampleBodies.where((body) => body.id == 'moon');
        if (moon.isNotEmpty) {
          track.add(moon.first);
          mansionIndices.add(_lunarMansionIndexFromBodies(sampleBodies, sampleTime));
        }
        for (final body in sampleBodies.where((body) => body.kind == CelestialKind.planet || body.kind == CelestialKind.sun)) {
          skyTracks.putIfAbsent(body.id, () => <CelestialBody>[]).add(body);
        }
      }
      _moonTrackBodies = List<CelestialBody>.unmodifiable(track);
      _moonTrackMansionIndices = List<int?>.unmodifiable(mansionIndices);
      _skyTrajectoryBodies = Map<String, List<CelestialBody>>.unmodifiable({
        for (final entry in skyTracks.entries) entry.key: List<CelestialBody>.unmodifiable(entry.value),
      });
    }
  }

  Future<void> _locate() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw StateError('إذن الموقع غير متاح');
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 12)),
      );
      if (!mounted) return;
      setState(() { _latitude = p.latitude; _longitude = p.longitude; _moonTrackEpochDay = null; _lastSkyTrackBuildAt = null; _recalculate(); });
      if (_alertsEnabled) {
        final events = _findUpcomingIngresses(DateTime.now());
        final count = await PlanetaryAlertService.scheduleIngresses(events);
        if (mounted) {
          setState(() {
            _scheduledAlertCount = count;
            _upcomingIngresses = events;
          });
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تحديد الموقع: $e')));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  int? _lunarMansionIndexAt(DateTime at) {
    final bodies = AstronomyService.calculate(utc: at.toUtc(), latitude: _latitude, longitude: _longitude);
    return _lunarMansionIndexFromBodies(bodies, at);
  }

  int? _lunarMansionIndexFromBodies(List<CelestialBody> bodies, DateTime at) {
    CelestialBody? moon;
    CelestialBody? sharatanA;
    CelestialBody? sharatanB;
    for (final body in bodies) {
      if (body.id == 'moon') moon = body;
      if (body.id == 'beta_ari') sharatanA = body;
      if (body.id == 'gamma_ari') sharatanB = body;
    }
    if (moon == null || sharatanA == null || sharatanB == null) return null;
    final epsilon = _trueObliquity(at);
    double longitude(CelestialBody body) {
      final ra = body.geocentricRightAscensionRadians ?? body.rightAscensionRadians;
      final dec = body.geocentricDeclinationRadians ?? body.declinationRadians;
      return (math.atan2(math.sin(ra) * math.cos(epsilon) + math.tan(dec) * math.sin(epsilon), math.cos(ra)) * 180 / math.pi + 360) % 360;
    }
    const width = 360 / 28;
    final firstMansionCenter = (longitude(sharatanA) + longitude(sharatanB)) / 2;
    final offset = (longitude(moon) - firstMansionCenter + width / 2 + 360) % 360;
    return (offset / width).floor().clamp(0, 27).toInt();
  }

  void _announceLunarMansionTransition(DateTime previous, DateTime next) {
    if (!mounted || !next.isAfter(previous)) return;
    final oldIndex = _lunarMansionIndexAt(previous);
    final newIndex = _lunarMansionIndexFromBodies(_bodies, next);
    if (oldIndex == null || newIndex == null || oldIndex == newIndex) return;
    final oldName = arabicLunarMansions[oldIndex].name;
    final newName = arabicLunarMansions[newIndex].name;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('انتقل القمر من منزلة $oldName إلى $newName')));
  }

  void _announceTransitions(DateTime previous, DateTime next) {
    if (!mounted || !next.isAfter(previous)) return;
    final before = _planetSigns(previous);
    final after = {
      for (final body in _bodies.where((body) => body.kind == CelestialKind.planet || body.kind == CelestialKind.sun || body.kind == CelestialKind.moon))
        body.id: _signFor(body, next),
    };
    for (final entry in after.entries) {
      if (before[entry.key] == entry.value) continue;
      final key = '${entry.key}:${entry.value}';
      if (_lastTransition == key) continue;
      _lastTransition = key;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(
            'عبور ${_planetNames[entry.key] ?? entry.key} إلى برج ${_zodiac[entry.value].name}',
          ),
          duration: const Duration(seconds: 5),
        ));
    }
  }

  Future<void> _restoreIngressAlerts() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (preferences.getBool('zodiac_ingress_alerts_enabled') != true) return;
      final granted = await PlanetaryAlertService.initializeAndRequestPermission();
      if (!granted) return;
      final events = _findUpcomingIngresses(DateTime.now());
      final count = await PlanetaryAlertService.scheduleIngresses(events);
      if (!mounted) return;
      setState(() {
        _alertsEnabled = true;
        _scheduledAlertCount = count;
        _upcomingIngresses = events;
      });
    } catch (_) {
      // Keep the observatory usable even if notification permission is absent.
    }
  }

  Future<void> _toggleIngressAlerts() async {
    if (_alertsEnabled) {
      await PlanetaryAlertService.cancelIngresses();
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('zodiac_ingress_alerts_enabled', false);
      if (mounted) {
        setState(() {
          _alertsEnabled = false;
          _scheduledAlertCount = 0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إيقاف تنبيهات عبور الكواكب')),
        );
      }
      return;
    }

    setState(() => _schedulingAlerts = true);
    try {
      final granted =
          await PlanetaryAlertService.initializeAndRequestPermission();
      if (!granted) {
        throw StateError('لم يتم منح إذن الإشعارات');
      }
      final events = _findUpcomingIngresses(DateTime.now());
      final count = await PlanetaryAlertService.scheduleIngresses(events);
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('zodiac_ingress_alerts_enabled', true);
      if (!mounted) return;
      setState(() {
        _alertsEnabled = true;
        _scheduledAlertCount = count;
        _upcomingIngresses = events;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تمت جدولة $count تنبيهاً للعبور خلال 45 يوماً')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر تفعيل التنبيهات: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _schedulingAlerts = false);
    }
  }

  List<PlanetaryIngressAlert> _findUpcomingIngresses(DateTime start) {
    const horizonHours = 24 * 45;
    const stepHours = 6;
    var intervalStart = start.toUtc();
    var currentSigns = _planetSigns(intervalStart);
    final alerts = <PlanetaryIngressAlert>[];

    for (var elapsed = stepHours;
        elapsed <= horizonHours;
        elapsed += stepHours) {
      final intervalEnd = start.toUtc().add(Duration(hours: elapsed));
      final nextSigns = _planetSigns(intervalEnd);
      for (final entry in nextSigns.entries) {
        final oldSign = currentSigns[entry.key];
        if (oldSign == null || oldSign == entry.value) continue;

        var left = intervalStart;
        var right = intervalEnd;
        while (right.difference(left).inSeconds > 60) {
          final midpoint = left.add(
            Duration(seconds: right.difference(left).inSeconds ~/ 2),
          );
          final midpointSign = _planetSigns(midpoint)[entry.key];
          if (midpointSign == oldSign) {
            left = midpoint;
          } else {
            right = midpoint;
          }
        }

        final planet = _planetNames[entry.key] ?? entry.key;
        final sign = _zodiac[entry.value].name;
        alerts.add(PlanetaryIngressAlert(
          title: 'عبور $planet إلى برج $sign',
          body: 'موعد العبور المحسوب فلكياً: '
              '${right.toLocal().toString().substring(0, 16)}. '
              'هذا وصف لموضع سماوي، وليس تنبؤاً بأحداث شخصية.',
          at: right,
        ));
      }
      intervalStart = intervalEnd;
      currentSigns = nextSigns;
    }

    alerts.sort((a, b) => a.at.compareTo(b.at));
    return alerts;
  }

  Map<String, int> _planetSigns(DateTime time) {
    final bodies = AstronomyService.calculate(utc: time.toUtc(), latitude: _latitude, longitude: _longitude);
    return {
      for (final body in bodies.where((b) => b.kind == CelestialKind.planet || b.kind == CelestialKind.sun || b.kind == CelestialKind.moon))
        body.id: _signFor(body, time),
    };
  }

  double _trueObliquity(DateTime at) {
    final jd = at.toUtc().millisecondsSinceEpoch / 86400000.0 + 2440587.5;
    return nutation.meanObliquity(jd) + nutation.nutation(jd).dEps;
  }

  int _signFor(CelestialBody body, [DateTime? at]) {
    // Coordinates are apparent equatorial positions; rotate them using the
    // true obliquity of the same date (mean obliquity + nutation in obliquity).
    final epsilon = _trueObliquity(at ?? _time);
    final ra = body.geocentricRightAscensionRadians ?? body.rightAscensionRadians;
    final dec = body.geocentricDeclinationRadians ?? body.declinationRadians;
    final longitude = math.atan2(
      math.sin(ra) * math.cos(epsilon) + math.tan(dec) * math.sin(epsilon),
      math.cos(ra),
    );
    final degrees = (longitude * 180 / math.pi + 360) % 360;
    return (degrees ~/ 30) % 12;
  }

  double _eclipticLongitude(CelestialBody body, [DateTime? at]) {
    final epsilon = _trueObliquity(at ?? _time);
    return math.atan2(
      math.sin(body.geocentricRightAscensionRadians ?? body.rightAscensionRadians) * math.cos(epsilon) +
          math.tan(body.geocentricDeclinationRadians ?? body.declinationRadians) * math.sin(epsilon),
      math.cos(body.geocentricRightAscensionRadians ?? body.rightAscensionRadians),
    );
  }

  double _angularSeparation(double first, double second) {
    final difference = ((first - second) * 180 / math.pi).abs() % 360;
    return difference > 180 ? 360 - difference : difference;
  }

  ({int rulerIndex, int hourNumber})? _planetaryHour(DateTime localTime) {
    final date = DateTime(localTime.year, localTime.month, localTime.day);
    final dayOfYear = date.difference(DateTime(date.year)).inDays + 1;
    final b = 2 * math.pi * (dayOfYear - 81) / 365;
    final equationMinutes = 9.87 * math.sin(2 * b) -
        7.53 * math.cos(b) - 1.5 * math.sin(b);
    final gamma = 2 * math.pi * (dayOfYear - 1) / 365;
    final declination = 0.006918 -
        0.399912 * math.cos(gamma) +
        0.070257 * math.sin(gamma) -
        0.006758 * math.cos(2 * gamma) +
        0.000907 * math.sin(2 * gamma) -
        0.002697 * math.cos(3 * gamma) +
        0.001480 * math.sin(3 * gamma);
    final lat = _latitude * math.pi / 180;
    final denominator = math.cos(lat) * math.cos(declination);
    if (denominator.abs() < 1e-10) return null;
    final cosHourAngle = (math.cos(90.833 * math.pi / 180) -
        math.sin(lat) * math.sin(declination)) / denominator;
    // No ordinary sunrise/sunset exists during polar day or polar night.
    if (cosHourAngle < -1 || cosHourAngle > 1) return null;
    final hourAngleDegrees = math.acos(cosHourAngle) * 180 / math.pi;
    final solarNoon = 720 - 4 * _longitude - equationMinutes +
        date.timeZoneOffset.inMinutes;
    final sunrise = solarNoon - 4 * hourAngleDegrees;
    final sunset = solarNoon + 4 * hourAngleDegrees;
    final minute = localTime.hour * 60 + localTime.minute;
    // DateTime.weekday: Monday=1 ... Sunday=7. The Chaldean day rulers
    // are Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn from Sunday.
    final weekdayRulers = <String>[
      'الشمس', 'القمر', 'المريخ', 'عطارد', 'المشتري', 'الزهرة', 'زحل',
    ];
    final startIndex = _chaldean.indexOf(weekdayRulers[localTime.weekday % 7]);
    if (minute >= sunrise && minute < sunset) {
      final daylightHour = ((minute - sunrise) /
          ((sunset - sunrise) / 12)).floor().clamp(0, 11).toInt();
      return (
        rulerIndex: (startIndex + daylightHour) % 7,
        hourNumber: daylightHour + 1,
      );
    }
    final nightLength = 1440 - (sunset - sunrise);
    final nightElapsed = minute >= sunset
        ? minute - sunset
        : minute + 1440 - sunset;
    final nightHour = (nightElapsed / (nightLength / 12))
        .floor().clamp(0, 11).toInt();
    return (
      rulerIndex: (startIndex + 12 + nightHour) % 7,
      hourNumber: 13 + nightHour,
    );
  }

  String _constellationName(CelestialBody body) {
    final ra = body.geocentricRightAscensionRadians ?? body.rightAscensionRadians;
    final dec = body.geocentricDeclinationRadians ?? body.declinationRadians;
    final epochYear = _time.year + _time.difference(DateTime(_time.year)).inDays / 365.25;
    final b1875 = precess.position(ra, dec, epochYear, 1875.0, 0, 0);
    final rightAscensionHours = b1875.ra * 12 / math.pi;
    final declinationDegrees = b1875.dec * 180 / math.pi;
    for (final region in iauConstellationRegions) {
      if (region.raLowerHours < rightAscensionHours && rightAscensionHours < region.raUpperHours && declinationDegrees > region.declinationLowerDegrees) {
        return iauConstellationArabicNames[region.abbreviation] ?? iauConstellationEnglishNames[region.abbreviation] ?? region.abbreviation;
      }
    }
    return 'غير محددة';
  }

  String _planetMotionLabel(CelestialBody body, CelestialBody? futureBody) {
    if (body.kind == CelestialKind.sun || body.kind == CelestialKind.moon || futureBody == null) return 'حركة ظاهرية مباشرة';
    var delta = (_eclipticLongitude(futureBody, _time.add(const Duration(hours: 24))) - _eclipticLongitude(body, _time)) * 180 / math.pi;
    delta = (delta + 540) % 360 - 180;
    if (delta < -.02) return 'حركة ظاهرية تراجعية';
    if (delta > .02) return 'حركة ظاهرية مباشرة';
    return 'قرب الثبات الظاهري';
  }

  Widget _planetSphere(CelestialBody body, CelestialBody? futureBody) {
    final colors = <String, Color>{
      'mercury': const Color(0xFF9B9A94), 'venus': const Color(0xFFE4C58B),
      'mars': const Color(0xFFC65D45), 'jupiter': const Color(0xFFD9A878),
      'saturn': const Color(0xFFC9B48A), 'sun': const Color(0xFFFFB84D),
      'moon': const Color(0xFFD8DCE4),
    };
    final color = colors[body.id] ?? body.color;
    final diameter = body.id == 'jupiter' ? 76.0 : body.id == 'saturn' ? 68.0 : 58.0;
    return SizedBox(
      width: 104, height: 122,
      child: Column(children: [
        SizedBox(
          width: diameter, height: diameter,
          child: CustomPaint(painter: _SpherePainter(color: color, saturn: body.id == 'saturn', moon: body.id == 'moon', moonWaxing: body.phaseName?.contains('متزايد') == true || body.phaseName == 'التربيع الأول', phase: body.illuminatedFraction ?? 1)),
        ),
        const SizedBox(height: 7),
        Text(body.nameAr, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
        Text('برج ${_zodiac[_signFor(body)].name}', style: const TextStyle(color: Color(0xFFE7C985), fontSize: 9)),
        Text('كوكبة ${_constellationName(body)}', style: const TextStyle(color: Colors.white38, fontSize: 8)),
        if (body.kind == CelestialKind.planet) Text(_planetMotionLabel(body, futureBody), style: const TextStyle(color: Colors.white38, fontSize: 8)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final planets = _bodies.where((b) => b.kind == CelestialKind.planet || b.kind == CelestialKind.sun || b.kind == CelestialKind.moon).toList();
    final futureBodies = _tab == 0 ? AstronomyService.calculate(utc: _time.toUtc().add(const Duration(hours: 24)), latitude: _latitude, longitude: _longitude) : const <CelestialBody>[];
    final futureById = {for (final body in futureBodies) body.id: body};
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg, foregroundColor: Colors.white,
        title: const Text('مرصد الكواكب والأبراج'),
        actions: [
          IconButton(
            tooltip: _alertsEnabled ? 'إيقاف تنبيهات العبور' : 'تفعيل تنبيهات العبور',
            onPressed: _schedulingAlerts ? null : _toggleIngressAlerts,
            icon: _schedulingAlerts
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(_alertsEnabled ? Icons.notifications_active : Icons.notifications_none),
          ),
          IconButton(onPressed: _locating ? null : _locate, icon: _locating ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location)),
        ],
      ),
      body: Column(children: [
        _tabs(),
        Expanded(child: IndexedStack(index: _tab, children: [
          _planetsView(planets, futureById),
          _zodiacView(),
          _clockView(),
          _assistantView(planets),
          _constellationsView(),
        ])),
      ]),
    );
  }

  Widget _tabs() => Padding(
    padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
    child: Row(children: [
      _tabButton(0, 'الكواكب'), _tabButton(1, 'الأبراج'), _tabButton(2, 'الساعة'), _tabButton(3, 'المساعد'), _tabButton(4, 'الكوكبات'),
    ]),
  );

  Widget _tabButton(int index, String label) => Expanded(child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 3),
    child: InkWell(
      onTap: () => setState(() => _tab = index),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(color: _tab == index ? _gold.withOpacity(.16) : Colors.white.withOpacity(.04), borderRadius: BorderRadius.circular(12), border: Border.all(color: _tab == index ? _gold.withOpacity(.7) : Colors.white12)),
        child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: _tab == index ? _gold : Colors.white60, fontSize: 10, fontWeight: FontWeight.w600)),
      ),
    ),
  ));

  Widget _planetsView(List<CelestialBody> planets, Map<String, CelestialBody> futureById) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text('عوالم النظام الشمسي', style: TextStyle(color: _gold, fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 5),
      const Text('تصوير كروي إيضاحي بتظليل حجمي؛ الأحجام والألوان ليست مقياساً نسبياً للمسافات الحقيقية.', style: TextStyle(color: Colors.white54, fontSize: 11)),
      const SizedBox(height: 18),
      Wrap(alignment: WrapAlignment.spaceAround, runSpacing: 18, children: [for (final body in planets) _planetSphere(body, futureById[body.id])]),
      const SizedBox(height: 14),
      _orbitVisualization(planets),
      const SizedBox(height: 12),
      _eventTimelinePanel(),
      const SizedBox(height: 18),
      _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('محاكاة الزمن', style: TextStyle(color: _gold, fontSize: 15, fontWeight: FontWeight.bold)),
        Text(_time.toLocal().toString().substring(0, 16), style: const TextStyle(color: Colors.white70)),
        Slider(
          value: _simulationOffsetHours.clamp(-720.0, 720.0),
          min: -720, max: 720, divisions: 1440,
          label: '${_simulationOffsetHours.toStringAsFixed(1)} ساعة',
          onChanged: (v) {
            final previous = _time;
            setState(() {
              _simulationOffsetHours = v;
              _time = DateTime.now().add(Duration(minutes: (v * 60).round()));
              _recalculate();
            });
            _announceLunarMansionTransition(previous, _time);
          },
        ),
        const SizedBox(height: 6),
        const Text('سرعة مرور الزمن', style: TextStyle(color: Colors.white60, fontSize: 11)),
        Wrap(spacing: 6, children: [
          for (final speed in <double>[1, 6, 24, 168])
            ChoiceChip(
              label: Text('${speed.toStringAsFixed(0)}×'),
              selected: _simulationSpeedHoursPerSecond == speed,
              onSelected: (_) => setState(() => _simulationSpeedHoursPerSecond = speed),
              selectedColor: _gold.withOpacity(.2),
              labelStyle: TextStyle(color: _simulationSpeedHoursPerSecond == speed ? _gold : Colors.white60),
            ),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          IconButton(
            tooltip: 'تشغيل المحاكاة',
            onPressed: _simulationTimer == null ? () {
              _simulationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
                if (!mounted) return;
                final previous = _time;
                setState(() {
                  _simulationOffsetHours += _simulationSpeedHoursPerSecond;
                  if (_simulationOffsetHours > 720) _simulationOffsetHours = -720;
                  _time = DateTime.now().add(Duration(minutes: (_simulationOffsetHours * 60).round()));
                  _recalculate();
                });
                _announceTransitions(previous, _time);
                _announceLunarMansionTransition(previous, _time);
              });
              setState(() {});
            } : null,
            icon: const Icon(Icons.play_arrow, color: _gold),
          ),
          IconButton(
            tooltip: 'إيقاف المحاكاة',
            onPressed: _simulationTimer == null ? null : () {
              _simulationTimer?.cancel();
              _simulationTimer = null;
              setState(() {});
            },
            icon: const Icon(Icons.pause, color: Colors.white70),
          ),
          IconButton(
            tooltip: 'العودة إلى الوقت الحالي',
            onPressed: () {
              _simulationTimer?.cancel();
              _simulationTimer = null;
              setState(() {
                _simulationOffsetHours = 0;
                _time = DateTime.now();
                _trajectoryHistory.clear();
                _recalculate();
              });
            },
            icon: const Icon(Icons.restart_alt, color: Colors.white70),
          ),
          const Spacer(),
          Text(_simulationTimer == null ? 'متوقفة' : '${_simulationSpeedHoursPerSecond.toStringAsFixed(0)} ساعة/ثانية', style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ]),
      ])),
      const SizedBox(height: 18),
      const Text('المواضع المدارية الدقيقة في المرصد الرئيسي تعتمد على حسابات Meeus وVSOP87. هذه اللوحة تقدم تصوراً بصرياً منفصلاً ولا تدّعي عرض صور فضائية حقيقية.', style: TextStyle(color: Colors.white38, fontSize: 11, height: 1.6)),
    ],
  );

  void _seekToIngress(PlanetaryIngressAlert event) {
    _simulationTimer?.cancel();
    _simulationTimer = null;
    final target = event.at.toLocal();
    final offset = target.difference(DateTime.now()).inSeconds / 3600.0;
    final previous = _time;
    setState(() {
      _simulationOffsetHours = offset;
      _time = target;
      _trajectoryHistory.clear();
      _recalculate();
    });
    _announceTransitions(previous, target);
    _announceLunarMansionTransition(previous, target);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('انتقلت المحاكاة إلى ${event.title}')),
    );
  }

  List<_ObservatoryTimelineEvent> _buildExtendedTimeline() {
    final now = DateTime.now();
    final cacheDay = DateTime(now.year, now.month, now.day);
    if (_timelineCacheDay == cacheDay && _timelineCacheLatitude == _latitude && _timelineCacheLongitude == _longitude && _timelineCacheIngressCount == _upcomingIngresses.length) return _timelineCache;
    final horizon = now.add(const Duration(days: 30));
    final events = <_ObservatoryTimelineEvent>[];
    var left = now;
    var leftBodies = AstronomyService.calculate(utc: left.toUtc(), latitude: _latitude, longitude: _longitude);
    var leftMansion = _lunarMansionIndexFromBodies(leftBodies, left);
    var leftAspects = _aspectOrbs(leftBodies, left);
    for (var sample = 1; sample <= 120; sample++) {
      final right = now.add(Duration(hours: sample * 6));
      if (right.isAfter(horizon)) break;
      final rightBodies = AstronomyService.calculate(utc: right.toUtc(), latitude: _latitude, longitude: _longitude);
      final rightMansion = _lunarMansionIndexFromBodies(rightBodies, right);
      if (leftMansion != null && rightMansion != null && leftMansion != rightMansion) {
        var lo = left, hi = right;
        while (hi.difference(lo).inSeconds > 60) {
          final mid = lo.add(Duration(seconds: hi.difference(lo).inSeconds ~/ 2));
          if (_lunarMansionIndexAt(mid) == leftMansion) { lo = mid; } else { hi = mid; }
        }
        events.add(_ObservatoryTimelineEvent(title: 'انتقال القمر: ${arabicLunarMansions[leftMansion].name} ← ${arabicLunarMansions[rightMansion].name}', detail: 'تغير موضع القمر عبر حدّ قطاع المنزل القمري المحسوب.', at: hi, kind: _TimelineEventKind.mansion));
      }
      final rightAspects = _aspectOrbs(rightBodies, right);
      for (final entry in rightAspects.entries) {
        final previous = leftAspects[entry.key];
        if (previous == null || previous <= entry.value || entry.value > 1.0) continue;
        var lo = left, hi = right;
        while (hi.difference(lo).inSeconds > 60) {
          final mid = lo.add(Duration(seconds: hi.difference(lo).inSeconds ~/ 2));
          final midBodies = AstronomyService.calculate(utc: mid.toUtc(), latitude: _latitude, longitude: _longitude);
          final orb = _aspectOrbs(midBodies, mid)[entry.key];
          if (orb == null || orb > 1.0) { lo = mid; } else { hi = mid; }
        }
        final parts = entry.key.split('|');
        final names = parts.take(2).map((id) => _planetNames[id] ?? id).join(' مع ');
        final aspectNames = ['اقتران', 'تسديس', 'تربيع', 'تثليث', 'مقابلة'];
        final aspectIndex = int.tryParse(parts.last) ?? 0;
        events.add(_ObservatoryTimelineEvent(title: 'اقتراب اتصال ${aspectNames[aspectIndex]}: $names', detail: 'دخل الهامش الزاوي البالغ درجة واحدة؛ وقت العبور تقديري بدقة النموذج.', at: hi, kind: _TimelineEventKind.aspect));
      }
      left = right; leftMansion = rightMansion; leftAspects = rightAspects;
    }
    events.addAll(_upcomingIngresses.map((e) => _ObservatoryTimelineEvent(title: e.title, detail: 'عبور حدّ البرج الاستوائي المحسوب.', at: e.at, kind: _TimelineEventKind.ingress)).where((e) => e.at.isAfter(now) && !e.at.isAfter(horizon)));
    events.sort((x, y) => x.at.compareTo(y.at));
    return events.take(36).toList();
  }

  Map<String, double> _aspectOrbs(List<CelestialBody> bodies, DateTime at) {
    final planets = bodies.where((b) => b.kind == CelestialKind.planet || b.kind == CelestialKind.sun).toList();
    const targets = <(double, int)>[(0, 0), (60, 1), (90, 2), (120, 3), (180, 4)];
    final result = <String, double>{};
    for (var i = 0; i < planets.length; i++) { for (var j = i + 1; j < planets.length; j++) {
      final first = planets[i], second = planets[j];
      final separation = _angularSeparation(_eclipticLongitude(first, at), _eclipticLongitude(second, at)) * 180 / math.pi;
      for (final target in targets) { result['${first.id}|${second.id}|${target.$2}'] = (separation - target.$1).abs(); }
    }}
    return result;
  }

  void _seekToTimelineEvent(_ObservatoryTimelineEvent event) {
    _simulationTimer?.cancel(); _simulationTimer = null;
    final target = event.at.toLocal(); final previous = _time;
    setState(() { _simulationOffsetHours = target.difference(DateTime.now()).inSeconds / 3600.0; _time = target; _trajectoryHistory.clear(); _moonTrackEpochDay = null; _lastSkyTrackBuildAt = null; _recalculate(); });
    _announceTransitions(previous, target); _announceLunarMansionTransition(previous, target);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('انتقلت المحاكاة إلى ${event.title}')));
  }

  Widget _eventTimelinePanel() {
    final events = _buildExtendedTimeline();
    return _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('الخط الزمني للأحداث السماوية', style: TextStyle(color: _gold, fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      const Text('عبورات الأبراج الاستوائية والاتصالات الزاوية وانتقالات قطاعات المنازل القمرية. اختر حدثاً لمعاينة السماء عند لحظته.', style: TextStyle(color: Colors.white54, fontSize: 10, height: 1.5)),
      const SizedBox(height: 8),
      if (events.isEmpty) const Text('لا توجد أحداث ضمن نافذة العرض الحالية.', style: TextStyle(color: Colors.white54, fontSize: 11))
      else ...events.map((event) => InkWell(onTap: () => _seekToTimelineEvent(event), borderRadius: BorderRadius.circular(8), child: Padding(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4), child: Row(children: [
        Icon(event.kind == _TimelineEventKind.aspect ? Icons.sync_alt : event.kind == _TimelineEventKind.mansion ? Icons.nightlight_round : Icons.event, color: _gold, size: 17), const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(event.title, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)), Text(event.detail, style: const TextStyle(color: Colors.white38, fontSize: 9)), Text(event.at.toLocal().toString().substring(0, 16), style: const TextStyle(color: Colors.white54, fontSize: 10))])),
        const Icon(Icons.play_circle_outline, color: Colors.white54, size: 18),
      ]))))
    ]));
  }

  String _planetArchetype(String planet) {
    const themes = <String, String>{
      'الشمس': 'الهوية والحيوية والظهور',
      'القمر': 'الإيقاع العاطفي والاحتياجات والتغير',
      'عطارد': 'التفكير والتواصل والتعلم',
      'الزهرة': 'القيم والذوق والعلاقات',
      'المريخ': 'الدافع والمبادرة وطريقة التصرف',
      'المشتري': 'التوسع والمعرفة والمعتقدات',
      'زحل': 'المسؤولية والحدود والبناء طويل الأمد',
    };
    return themes[planet] ?? 'الموضوعات المرتبطة بالجرم';
  }

  String _ingressInterpretation(PlanetaryIngressAlert event) {
    var sign = _zodiac.first;
    for (final candidate in _zodiac) {
      if (event.title.endsWith(candidate.name)) {
        sign = candidate;
        break;
      }
    }
    var planet = 'الكوكب';
    for (final name in _planetNames.values) {
      if (event.title.contains(name)) {
        planet = name;
        break;
      }
    }
    return 'في القراءة التنجيمية التراثية: يرمز ${_planetArchetype(planet)} '
        'عند مروره ببرج ${sign.name} ذي عنصر ${sign.element} وحاكم تقليدي ${sign.ruler}. '
        'موضوعات البرج: ${sign.themes}. التحديات الرمزية: ${sign.balance}. '
        'هذا تأويل ثقافي لا يثبت أثراً فيزيائياً ولا يتنبأ بحدث شخصي.';
  }

  String _aspectInterpretation(String aspect) {
    switch (aspect) {
      case 'اقتران': return 'يرمز تقليدياً إلى تركيز موضوعي أو بداية دورة مشتركة؛ لا يثبت تأثيراً سببياً.';
      case 'تسديس': return 'يرمز إلى فرصة تعاون أو تيسير؛ وهو وصف رمزي لا تنبؤ.';
      case 'تربيع': return 'يرمز إلى توتر أو تعارض بين موضوعين يستدعيان الموازنة؛ لا يعني وقوع ضرر.';
      case 'تثليث': return 'يرمز إلى الانسجام وسهولة الجمع بين الموضوعين؛ ليس ضماناً لنتيجة.';
      case 'مقابلة': return 'ترمز إلى قطبين متقابلين أو حاجة إلى موازنة؛ لا تعني مواجهة حتمية.';
      default: return 'زاوية هندسية بين اتجاهين سماويين.';
    }
  }

  Widget _orbitVisualization(List<CelestialBody> planets) {
    final positions = <String, double>{
      for (final body in planets)
        body.id: (_eclipticLongitude(body, _time) * 180 / math.pi + 360) % 360,
    };
    final aspects = <_AspectVisual>[];
    final futureBodies = AstronomyService.calculate(
      utc: _time.toUtc().add(const Duration(hours: 6)),
      latitude: _latitude, longitude: _longitude,
    );
    final futureById = {for (final body in futureBodies) body.id: body};
    const targets = <(double, int)>[(0, 0), (60, 1), (90, 2), (120, 3), (180, 4)];
    for (var i = 0; i < planets.length; i++) {
      for (var j = i + 1; j < planets.length; j++) {
        final first = planets[i], second = planets[j];
        final separation = _angularSeparation(
          _eclipticLongitude(first, _time), _eclipticLongitude(second, _time),
        );
        final futureFirst = futureById[first.id], futureSecond = futureById[second.id];
        final futureSeparation = futureFirst == null || futureSecond == null
          ? separation
          : _angularSeparation(
              _eclipticLongitude(futureFirst, _time.add(const Duration(hours: 6))),
              _eclipticLongitude(futureSecond, _time.add(const Duration(hours: 6))),
            );
        for (final target in targets) {
          final orb = (separation - target.$1).abs();
          if (orb <= 6) {
            final futureOrb = (futureSeparation - target.$1).abs();
            aspects.add(_AspectVisual(
              first: first.id, second: second.id, kind: target.$2,
              applying: futureOrb < orb,
            ));
            break;
          }
        }
      }
    }
    return _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('المشهد المداري والاتصالات', style: TextStyle(color: _gold, fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      const Text('إسقاط تخطيطي للطول الكسوفي؛ أنصاف الحلقات موزعة بصرياً ولا تمثل أنصاف أقطار المدارات أو المسافات الحقيقية.', style: TextStyle(color: Colors.white54, fontSize: 10)),
      const SizedBox(height: 8),
      SizedBox(height: 245, width: double.infinity, child: CustomPaint(painter: _OrbitAspectPainter(longitudes: positions, aspects: aspects, trails: _trajectoryHistory.map((key, value) => MapEntry(key, List<double>.unmodifiable(value)))))),
      Text('الاتصالات ضمن هامش 6°: ${aspects.length} · المتقاربة: ${aspects.where((a) => a.applying).length} · المنفصلة: ${aspects.where((a) => !a.applying).length}', style: const TextStyle(color: Colors.white60, fontSize: 11)),
      const Text('يُحدد التقارب والانفصال بمقارنة هامش الزاوية بعد ست ساعات مع الهامش الحالي.', style: TextStyle(color: Colors.white38, fontSize: 10)),
    ]));
  }

  CelestialBody? _firstBodyOfKind(CelestialKind kind) {
    for (final body in _bodies) {
      if (body.kind == kind) return body;
    }
    return null;
  }

  ({LunarMansionSpec mansion, double longitude, double progress})? _currentLunarMansion(CelestialBody? moon) {
    CelestialBody? sharatanA;
    CelestialBody? sharatanB;
    for (final body in _bodies) {
      if (body.id == 'beta_ari') sharatanA = body;
      if (body.id == 'gamma_ari') sharatanB = body;
    }
    if (moon == null || sharatanA == null || sharatanB == null) return null;
    final moonLongitude = (_eclipticLongitude(moon, _time) * 180 / math.pi + 360) % 360;
    final firstMansionCenter = ((_eclipticLongitude(sharatanA, _time) + _eclipticLongitude(sharatanB, _time)) / 2 * 180 / math.pi + 360) % 360;
    const width = 360 / 28;
    // Equal-step locator anchored to the first Arabic station (Al-Sharatan).
    // Historical asterisms remain irregular and are shown as separate anchors.
    final offset = (moonLongitude - firstMansionCenter + width / 2 + 360) % 360;
    final index = (offset / width).floor().clamp(0, 27).toInt();
    final progress = (offset - index * width) / width;
    return (mansion: arabicLunarMansions[index], longitude: moonLongitude, progress: progress);
  }

  String? _nearestAnchorForMansion(LunarMansionSpec mansion, CelestialBody? moon) {
    if (moon == null) return null;
    CelestialBody? bestStar;
    var bestAngle = double.infinity;
    final moonRa = moon.geocentricRightAscensionRadians ?? moon.rightAscensionRadians;
    final moonDec = moon.geocentricDeclinationRadians ?? moon.declinationRadians;
    for (final id in mansion.anchorStarIds) {
      for (final star in _bodies) {
        if (star.id != id) continue;
        final dot = math.sin(moonDec) * math.sin(star.declinationRadians) +
            math.cos(moonDec) * math.cos(star.declinationRadians) * math.cos(moonRa - star.rightAscensionRadians);
        final angle = math.acos(dot.clamp(-1.0, 1.0).toDouble()) * 180 / math.pi;
        if (angle < bestAngle) { bestAngle = angle; bestStar = star; }
      }
    }
    if (bestStar == null) return null;
    return '${bestStar.nameAr}، الفصل الزاوي ${bestAngle.toStringAsFixed(1)}°';
  }

  Widget _lunarMansionPanel() {
    final moon = _firstBodyOfKind(CelestialKind.moon);
    final current = _currentLunarMansion(moon);
    final anchor = current == null ? null : _nearestAnchorForMansion(current.mansion, moon);
    return _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('منزلة القمر العربية الحالية', style: TextStyle(color: _gold, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text(current == null
          ? 'بيانات القمر أو نجمي الشرطين غير متاحة.'
          : 'المنزلة ${current.mansion.number}: ${current.mansion.name} — ${current.mansion.asterism}. الطول الكسوفي للقمر ${current.longitude.toStringAsFixed(2)}°.',
        style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.6)),
      if (current != null && anchor != null)
        Text('أقرب نجم مرجعي في هذه المجموعة: $anchor', style: const TextStyle(color: Colors.white54, fontSize: 10)),
      if (current != null) ...[
        const SizedBox(height: 7),
        ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: current.progress, minHeight: 6, backgroundColor: Colors.white12, color: _gold)),
        const SizedBox(height: 4),
        Text('تقدم القمر داخل القطاع التقريبي: ${(current.progress * 100).toStringAsFixed(0)}%', style: const TextStyle(color: Colors.white38, fontSize: 10)),
      ],
      const SizedBox(height: 4),
      const Text('نموذج فهرسة تقريبي يبدأ من متوسط نجمي الشرطين بخطوات 12.857°؛ النجوم المرجعية تصف الأشكال التراثية ولا تجعل حدودها قطاعات متساوية.', style: TextStyle(color: Colors.white38, fontSize: 10)),
    ]));
  }

  Widget _moonPhasePanel() {
    final moon = _firstBodyOfKind(CelestialKind.moon);
    if (moon == null) return const SizedBox.shrink();
    final fraction = moon.illuminatedFraction;
    return _panel(child: Row(children: [
      const Icon(Icons.nightlight_round, color: _gold, size: 28),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('طور القمر', style: TextStyle(color: _gold, fontWeight: FontWeight.bold)),
        Text(moon.phaseName ?? 'غير محدد', style: const TextStyle(color: Colors.white70, fontSize: 13)),
        Text(fraction == null ? 'نسبة الإضاءة غير متاحة' : 'القرص مضاء بنسبة ${(fraction * 100).toStringAsFixed(1)}%', style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ])),
    ]));
  }

  Widget _constellationsView() {
    final stars = _bodies.where((b) => b.kind == CelestialKind.star).toList();
    final skyBodies = _bodies.where((b) =>
      b.kind == CelestialKind.star || b.kind == CelestialKind.planet ||
      b.kind == CelestialKind.sun || b.kind == CelestialKind.moon).toList();
    CelestialBody? selected;
    for (final body in skyBodies) {
      if (body.id == _selectedSkyBodyId) { selected = body; break; }
    }
    final available = stars.map((s) => s.id).toSet();
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('خريطة السماء التفاعلية', style: TextStyle(color: _gold, fontSize: 21, fontWeight: FontWeight.bold)),
      const SizedBox(height: 5),
      const Text('كبّر الخريطة بإصبعين واسحبها لاستكشاف السماء. المس أي نجم أو كوكب لعرض بياناته. المسار الأزرق يوضح حركة القمر المحسوبة خلال سبعة أيام قبل الوقت المحدد وبعده.', style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.6)),
      const SizedBox(height: 12),
      _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('خريطة السماء', style: TextStyle(color: _gold, fontWeight: FontWeight.bold))),
          IconButton(tooltip: 'إعادة ضبط التكبير', onPressed: () { _skyTransformationController.value = Matrix4.identity(); }, icon: const Icon(Icons.center_focus_strong, color: Colors.white70, size: 19)),
        ]),
        Wrap(spacing: 5, runSpacing: 2, children: [
          _skyLayerChip('حدود IAU', _showIauBoundaries, (v) => setState(() => _showIauBoundaries = v)),
          _skyLayerChip('أشكال الكوكبات', _showConstellationFigures, (v) => setState(() => _showConstellationFigures = v)),
          _skyLayerChip('أسماء النجوم', _showStarLabels, (v) => setState(() => _showStarLabels = v)),
          _skyLayerChip('مراجع المنازل', _showMansionAnchors, (v) => setState(() => _showMansionAnchors = v)),
        ]),
        const SizedBox(height: 8),
        SizedBox(
          height: 330,
          width: double.infinity,
          child: LayoutBuilder(builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            return ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: InteractiveViewer(
                transformationController: _skyTransformationController,
                minScale: 1, maxScale: 8, boundaryMargin: const EdgeInsets.all(80),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) {
                    final point = details.localPosition;
                    CelestialBody? nearest;
                    var nearestDistance = 22.0;
                    for (final body in skyBodies) {
                      final p = _skyPoint(body, size);
                      final distance = (p - point).distance;
                      if (distance < nearestDistance) {
                        nearestDistance = distance;
                        nearest = body;
                      }
                    }
                    String? nearestConstellation;
                    var nearestLineDistance = 18.0;
                    final starsById = {for (final star in stars) star.id: star};
                    for (final entry in _constellationPatterns.entries) {
                      for (final segment in entry.value) {
                        final first = starsById[segment.$1];
                        final second = starsById[segment.$2];
                        if (first == null || second == null) continue;
                        final a = _skyPoint(first, size);
                        final b = _skyPoint(second, size);
                        final delta = b - a;
                        final lengthSquared = delta.dx * delta.dx + delta.dy * delta.dy;
                        if (lengthSquared == 0) continue;
                        final projection = (((point.dx - a.dx) * delta.dx +
                          (point.dy - a.dy) * delta.dy) / lengthSquared)
                          .clamp(0.0, 1.0).toDouble();
                        final closest = a + delta * projection;
                        final distance = (point - closest).distance;
                        if (distance < nearestLineDistance) {
                          nearestLineDistance = distance;
                          nearestConstellation = _constellationName(first);
                        }
                      }
                    }
                    if (nearestConstellation != null) {
                      setState(() {
                        _selectedConstellation = nearestConstellation;
                        _selectedSkyBodyId = nearest?.id;
                      });
                    } else if (nearest != null) {
                      final selectedId = nearest.id;
                      setState(() {
                        _selectedSkyBodyId = selectedId;
                        _selectedConstellation = _constellationName(nearest!);
                      });
                    } else {
                      final region = _constellationAtMapPoint(point, size);
                      if (region != null) setState(() => _selectedConstellation = region);
                    }
                  },
                  child: CustomPaint(
                    size: size,
                    painter: _ConstellationSkyPainter(
                      stars: stars, bodies: skyBodies, moonTrack: _moonTrackBodies,
                      moonTrackMansionIndices: _moonTrackMansionIndices,
                      skyTrajectories: _skyTrajectoryBodies,
                      currentMansionIndex: _lunarMansionIndexFromBodies(_bodies, _time),
                      epochYear: _time.year + _time.difference(DateTime(_time.year)).inDays / 365.25,
                      selectedBodyId: _selectedSkyBodyId,
                      selectedConstellation: _selectedConstellation,
                      showBoundaries: _showIauBoundaries,
                      showFigures: _showConstellationFigures,
                      showLabels: _showStarLabels,
                      showMansionAnchors: _showMansionAnchors,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 7),
        const Wrap(spacing: 12, runSpacing: 5, children: [
          _SkyLegend(color: Color(0xFF72BFE8), label: 'مسار القمر'),
          _SkyLegend(color: Color(0xFFE7C985), label: 'مراجع المنازل'),
          _SkyLegend(color: Color(0xFF8EA2BF), label: 'حدود الكوكبات'),
          _SkyLegend(color: Color(0xFFFFC45C), label: 'الكواكب'),
        ]),
        const SizedBox(height: 8),
        if (_selectedConstellation != null) _selectedConstellationPanel(_selectedConstellation!, stars),
        if (selected != null) _selectedSkyBodyPanel(selected),
        if (selected == null)
          const Text('اختر نقطة مضيئة على الخريطة لعرض الاسم والإحداثيات والقدر والمسافة والكوكبة.', style: TextStyle(color: Colors.white38, fontSize: 10)),
        const SizedBox(height: 5),
        const Text('الإسقاط مسطح لإحداثيات السماء؛ الحدود الرسمية مناطق IAU وليست خطوط توصيل النجوم. مسار القمر مأخوذ من حسابات موضعه الفعلية عند عينات زمنية يومية.', style: TextStyle(color: Colors.white38, fontSize: 10, height: 1.5)),
      ])),
      const SizedBox(height: 12),
      _lunarMansionPanel(),
      const SizedBox(height: 8),
      _moonPhasePanel(),
      const SizedBox(height: 12),
      _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('المنازل العربية الثمانية والعشرون', style: TextStyle(color: _gold, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...arabicLunarMansions.map((m) {
          final ids = m.anchorStarIds.where(available.contains).toList();
          return Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 25, child: Text('${m.number}.', style: const TextStyle(color: _gold, fontSize: 11))),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${m.name} — ${m.asterism}', style: const TextStyle(color: Colors.white70, fontSize: 11)),
              Text(ids.isEmpty ? m.note : 'المراجع المتاحة: ${ids.join('، ')}', style: const TextStyle(color: Colors.white38, fontSize: 10, height: 1.4)),
            ])),
          ]));
        }),
      ])),
    ]);
  }

  Widget _skyLayerChip(String label, bool selected, ValueChanged<bool> onChanged) =>
    FilterChip(label: Text(label, style: const TextStyle(fontSize: 10)),
      selected: selected, onSelected: onChanged,
      selectedColor: _gold.withOpacity(.2),
      checkmarkColor: _gold,
      labelStyle: TextStyle(color: selected ? _gold : Colors.white60));

  String? _constellationAtMapPoint(Offset point, Size size) {
    if (size.width <= 0 || size.height <= 0 ||
        point.dx < 0 || point.dx > size.width ||
        point.dy < 0 || point.dy > size.height) return null;
    final raJ2000 = (1 - point.dx / size.width) * 2 * math.pi;
    final decJ2000 = (.5 - point.dy / size.height) * math.pi;
    final b1875 = precess.position(raJ2000, decJ2000, 2000.0, 1875.0, 0, 0);
    final hours = b1875.ra * 12 / math.pi;
    final degrees = b1875.dec * 180 / math.pi;
    for (final region in iauConstellationRegions) {
      if (region.raLowerHours < hours && hours < region.raUpperHours &&
          degrees > region.declinationLowerDegrees) {
        return iauConstellationArabicNames[region.abbreviation] ??
          iauConstellationEnglishNames[region.abbreviation] ??
          region.abbreviation;
      }
    }
    return null;
  }

  Offset _skyPoint(CelestialBody body, Size size) {
    final j2000 = precess.position(body.rightAscensionRadians,
      body.declinationRadians,
      _time.year + _time.difference(DateTime(_time.year)).inDays / 365.25,
      2000.0, 0, 0);
    final ra = (j2000.ra % (2 * math.pi) + 2 * math.pi) % (2 * math.pi);
    return Offset(size.width * (1 - ra / (2 * math.pi)),
      size.height * (.5 - j2000.dec / math.pi));
  }

  Widget _selectedConstellationPanel(String name, List<CelestialBody> stars) {
    final members = stars.where((star) => _constellationName(star) == name).toList()
      ..sort((a, b) => a.magnitude.compareTo(b.magnitude));
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF14243A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFFD27A).withOpacity(.55)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('كوكبة $name', style: const TextStyle(color: Color(0xFFFFD27A), fontSize: 16, fontWeight: FontWeight.bold))),
          Text('${members.length} نجوم مرجعية', style: const TextStyle(color: Colors.white54, fontSize: 10)),
          IconButton(
            tooltip: 'إلغاء تحديد الكوكبة',
            onPressed: () => setState(() => _selectedConstellation = null),
            icon: const Icon(Icons.close, color: Colors.white54, size: 17),
          ),
        ]),
        const Text('تحديد المنطقة وفق حدود الاتحاد الفلكي الدولي IAU بإحداثيات B1875. خطوط توصيل النجوم رسم إرشادي وليست حدود المنطقة.', style: TextStyle(color: Colors.white54, fontSize: 10, height: 1.5)),
        const SizedBox(height: 6),
        if (members.isEmpty)
          const Text('لا تتوفر نجوم هذا الرسم ضمن بيانات الرصد الحالية.', style: TextStyle(color: Colors.white54, fontSize: 11))
        else
          Wrap(spacing: 6, runSpacing: 5, children: members.map((star) => Chip(
            visualDensity: VisualDensity.compact,
            backgroundColor: Colors.white.withOpacity(.05),
            label: Text('${star.nameAr} · ${star.magnitude.toStringAsFixed(1)}', style: const TextStyle(color: Colors.white70, fontSize: 10)),
          )).toList()),
      ]),
    );
  }

  Widget _selectedSkyBodyPanel(CelestialBody body) {
    final isStar = body.kind == CelestialKind.star;
    final raHours = body.rightAscensionRadians * 12 / math.pi;
    final decDegrees = body.declinationRadians * 180 / math.pi;
    final distance = body.distanceLightYears != null
      ? '${body.distanceLightYears!.toStringAsFixed(1)} سنة ضوئية'
      : body.distanceAu != null
        ? '${body.distanceAu!.toStringAsFixed(5)} وحدة فلكية'
        : body.distanceKilometers != null
          ? '${body.distanceKilometers!.toStringAsFixed(0)} كم' : 'غير متاح';
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(color: const Color(0xFF14243A), borderRadius: BorderRadius.circular(10), border: Border.all(color: _gold.withOpacity(.45))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(body.nameAr, style: const TextStyle(color: _gold, fontSize: 16, fontWeight: FontWeight.bold))),
          Text(body.nameEn, style: const TextStyle(color: Colors.white54, fontSize: 10)),
          IconButton(tooltip: 'إلغاء التحديد', onPressed: () => setState(() => _selectedSkyBodyId = null), icon: const Icon(Icons.close, color: Colors.white54, size: 17)),
        ]),
        _fact('النوع', isStar ? 'نجم' : body.kind == CelestialKind.planet ? 'كوكب' : body.kind == CelestialKind.moon ? 'القمر' : 'الشمس'),
        _fact('المطلع المستقيم', '${raHours.toStringAsFixed(3)} ساعة'),
        _fact('الميل السماوي', '${decDegrees.toStringAsFixed(3)}°'),
        _fact('القدر الظاهري', body.magnitude.toStringAsFixed(2)),
        _fact('المسافة', distance),
        _fact('البرج الاستوائي', _zodiac[_signFor(body)].name),
        _fact('كوكبة IAU', _constellationName(body)),
        if (body.phaseName != null) _fact('طور القمر', body.phaseName!),
        if (body.illuminatedFraction != null) _fact('الإضاءة', '${(body.illuminatedFraction! * 100).toStringAsFixed(1)}%'),
        Text(body.note, style: const TextStyle(color: Colors.white38, fontSize: 10, height: 1.5)),
      ]),
    );
  }

  double _ascendantLongitude() {
    final utc = _time.toUtc();
    final jd = utc.millisecondsSinceEpoch / 86400000.0 + 2440587.5;
    // Apparent Greenwich sidereal time includes nutation; use the same
    // sidereal-time convention as AstronomyService before adding east longitude.
    final apparentSiderealDegrees = sidereal.apparent(jd) / 240.0;
    final theta = ((apparentSiderealDegrees + _longitude) % 360) *
        math.pi / 180;
    final latitude = _latitude * math.pi / 180;
    final epsilon = _trueObliquity(_time);
    // Select the eastern horizon intersection (the rising ecliptic point).
    // The +π quadrant shift is essential; without it the opposite horizon
    // point is returned for ordinary equatorial cases.
    final asc = math.atan2(
      -math.cos(theta),
      math.sin(epsilon) * math.tan(latitude) + math.cos(epsilon) * math.sin(theta),
    ) + math.pi;
    return (asc * 180 / math.pi + 360) % 360;
  }

  List<int> _houseSigns() {
    final ascendant = _ascendantLongitude();
    final firstCusp = _houseSystem == 0
        ? ascendant
        : (ascendant ~/ 30) * 30.0;
    return List<int>.generate(
      12,
      (i) => (((firstCusp + i * 30) % 360) ~/ 30) % 12,
    );
  }

  double _houseCuspLongitude(int index) {
    final ascendant = _ascendantLongitude();
    final firstCusp = _houseSystem == 0
        ? ascendant
        : (ascendant ~/ 30) * 30.0;
    return (firstCusp + index * 30) % 360;
  }

  Widget _zodiacView() {
    final sign = _zodiac[_selectedSign];
    final ascendant = _ascendantLongitude();
    final ascendantSign = _zodiac[(ascendant ~/ 30) % 12];
    final houseSigns = _houseSigns();
    final houseCusps = List<double>.generate(12, _houseCuspLongitude);
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('دائرة البروج الاثنا عشر', style: TextStyle(color: _gold, fontSize: 21, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('الأبراج الاستوائية مقاطع حسابية من 30° على دائرة الكسوف، وليست هي كوكبات النجوم ذات الحدود غير المتساوية.', style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.5)),
      const SizedBox(height: 14),
      SizedBox(height: 290, child: CustomPaint(painter: _ZodiacWheelPainter(selected: _selectedSign))),
      const SizedBox(height: 12),
      _lunarMansionPanel(),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: List.generate(12, (i) => ChoiceChip(label: Text('${_zodiac[i].glyph} ${_zodiac[i].name}'), selected: i == _selectedSign, onSelected: (_) => setState(() => _selectedSign = i), selectedColor: _gold.withOpacity(.2), labelStyle: TextStyle(color: i == _selectedSign ? _gold : Colors.white70)))),
      const SizedBox(height: 14),
      _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${sign.glyph}  ${sign.name} — ${sign.english}', style: const TextStyle(color: _gold, fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        _fact('العنصر', sign.element), _fact('الحاكم التقليدي', sign.ruler),
        _fact('الموضوعات في التنجيم', sign.themes),
        _fact('التحديات والتوازن', sign.balance),
      ])),
      const SizedBox(height: 12),
      _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('المنازل الاثنتا عشرة — ${_houseSystem == 0 ? 'البيوت المتساوية' : 'البرج الكامل'}', style: const TextStyle(color: _gold, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          ChoiceChip(label: const Text('متساوية'), selected: _houseSystem == 0, onSelected: (_) => setState(() => _houseSystem = 0)),
          ChoiceChip(label: const Text('البرج الكامل'), selected: _houseSystem == 1, onSelected: (_) => setState(() => _houseSystem = 1)),
        ]),
        const SizedBox(height: 6),
        Text('الطالع الشرقي: ${ascendantSign.glyph} ${ascendantSign.name} عند ${(ascendant % 30).toStringAsFixed(2)}° — الطول ${ascendant.toStringAsFixed(2)}°', style: const TextStyle(color: Colors.white60, fontSize: 11)),
        const SizedBox(height: 8),
        ...List.generate(12, (i) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Text('البيت ${i + 1}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const Spacer(),
            Text('${_zodiac[houseSigns[i]].glyph} ${_zodiac[houseSigns[i]].name} · ${(houseCusps[i] % 30).toStringAsFixed(1)}°', style: const TextStyle(color: _gold, fontSize: 12)),
            const SizedBox(width: 8),
            Text(_houseTopics[i], style: const TextStyle(color: Colors.white38, fontSize: 10)),
          ]),
        )),
      ])),
      const SizedBox(height: 12),
      _panel(child: const Text('هذا عرض لحظي انطلاقاً من الطالع وموقع الجهاز ووقته، وليس خريطة ميلاد شخصية. اختر البيوت المتساوية (تبدأ من درجة الطالع) أو البرج الكامل (يبدأ البيت الأول من 0° البرج الصاعد). نظام Placidus وبيانات الميلاد غير مفعّلين هنا.', style: TextStyle(color: Colors.white60, height: 1.6, fontSize: 11))),
    ]);
  }

  Widget _clockView() {
    final now = _time;
    final planetaryHour = _planetaryHour(now);
    final ruler = planetaryHour == null
        ? null
        : _chaldean[planetaryHour.rulerIndex];
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('الساعة الكوكبية', style: TextStyle(color: _gold, fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      _panel(child: Column(children: [
        const Text('الكوكب الحاكم — محسوب من الشروق والغروب محلياً', style: TextStyle(color: Colors.white54)),
        const SizedBox(height: 10),
        Text(ruler ?? 'غير متاحة عند غياب الشروق أو الغروب', textAlign: TextAlign.center, style: const TextStyle(color: _gold, fontSize: 20, fontWeight: FontWeight.bold)),
        Text(now.toLocal().toString().substring(0, 16), style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 5),
        if (planetaryHour != null)
          Text('الساعة الكوكبية رقم ${planetaryHour.hourNumber} من 24', style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ])),
      const SizedBox(height: 12),
      _panel(child: const Text('تُقدّر أوقات الشروق والغروب بخوارزمية شمسية قياسية مع تصحيح الانكسار عند الأفق، ثم تُقسم الفترتان إلى 12 ساعة نهارية و12 ليلية وفق ترتيب الكواكب التقليدي. قرب الدائرة القطبية قد لا تكون النتيجة صالحة.', style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.7))),
      const SizedBox(height: 12),
      for (var i = 0; i < 7; i++) _panel(child: Row(children: [Text(_chaldean[i], style: const TextStyle(color: _gold)), const Spacer(), Text('ترتيب كوكبي تقليدي ${i + 1}', style: const TextStyle(color: Colors.white54, fontSize: 11))])),
    ]);
  }

  Future<void> _askLocalAstronomyAssistant(String evidence) async {
    final question = _assistantController.text.trim();
    if (question.isEmpty || _assistantBusy) return;
    final nucleus = NucleusService();
    if (!nucleus.isModelLoaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('حمّل نموذج GGUF المحلي من شاشة النواة أولاً لتفعيل الشرح التوليدي.'),
          duration: Duration(seconds: 5),
        ),
      );
      return;
    }
    setState(() {
      _assistantBusy = true;
      _assistantAnswer = null;
    });
    try {
      final answer = await nucleus.generateGroundedAnswer(
        question: question,
        evidence: evidence,
        maxTokens: 420,
      );
      if (mounted) setState(() => _assistantAnswer = answer);
    } catch (error) {
      if (mounted) {
        setState(() => _assistantAnswer = 'تعذر تشغيل النموذج المحلي: $error');
      }
    } finally {
      if (mounted) setState(() => _assistantBusy = false);
    }
  }

  Widget _assistantView(List<CelestialBody> planets) {
    final entries = planets.map((b) {
      final longitude =
          (_eclipticLongitude(b, _time) * 180 / math.pi + 360) % 360;
      final sign = _zodiac[_signFor(b, _time)];
      return '${b.nameAr}: برج ${sign.name}، كوكبة ${_constellationName(b)}، عند ${(longitude % 30).toStringAsFixed(2)}° داخل البرج، '
          'طول كسوفي ${longitude.toStringAsFixed(2)}°، ارتفاع ${b.altitude.toStringAsFixed(1)}°، سمت ${b.azimuth.toStringAsFixed(1)}°';
    }).join('\n');
    final moon = _firstBodyOfKind(CelestialKind.moon);
    final lunarMatch = _currentLunarMansion(moon);
    final lunarAnchor = lunarMatch == null ? null : _nearestAnchorForMansion(lunarMatch.mansion, moon);
    final lunarEvidence = lunarMatch == null
        ? 'لا تتوفر بيانات القمر أو الثريا لحساب المنزل.'
        : 'المنزلة ${lunarMatch.mansion.name} (${lunarMatch.mansion.asterism})، طول القمر الكسوفي ${lunarMatch.longitude.toStringAsFixed(2)}°، تقدم القطاع ${(lunarMatch.progress * 100).toStringAsFixed(0)}%. أقرب نجم مرجعي في المجموعة: ${lunarAnchor ?? 'غير متاح'}. النموذج تقريبي.';
    final motionFutureBodies = AstronomyService.calculate(
      utc: _time.toUtc().add(const Duration(hours: 24)),
      latitude: _latitude,
      longitude: _longitude,
    );
    final motionFutureById = {for (final body in motionFutureBodies) body.id: body};
    final aspectFutureBodies = AstronomyService.calculate(
      utc: _time.toUtc().add(const Duration(hours: 6)),
      latitude: _latitude,
      longitude: _longitude,
    );
    final aspectFutureById = {for (final body in aspectFutureBodies) body.id: body};
    final motionLines = planets.where((body) => body.kind == CelestialKind.planet).map((body) => '${body.nameAr}: ${_planetMotionLabel(body, motionFutureById[body.id])}').join('؛ ');
    final aspectLines = <String>[];
    const aspectTargets = <(double, String)>[
      (0, 'اقتران'), (60, 'تسديس'), (90, 'تربيع'),
      (120, 'تثليث'), (180, 'مقابلة'),
    ];
    for (var i = 0; i < planets.length; i++) {
      for (var j = i + 1; j < planets.length; j++) {
        final separation = _angularSeparation(
          _eclipticLongitude(planets[i], _time), _eclipticLongitude(planets[j], _time),
        );
        for (final target in aspectTargets) {
          final orb = (separation - target.$1).abs();
          if (orb <= 6) {
            final futureFirst = aspectFutureById[planets[i].id];
            final futureSecond = aspectFutureById[planets[j].id];
            final futureSeparation = futureFirst == null || futureSecond == null
                ? separation
                : _angularSeparation(_eclipticLongitude(futureFirst, _time.add(const Duration(hours: 6))), _eclipticLongitude(futureSecond, _time.add(const Duration(hours: 6))));
            final futureOrb = (futureSeparation - target.$1).abs();
            final motion = futureOrb < orb ? 'يتقارب خلال الساعات الست التالية' : futureOrb > orb ? 'ينفصل خلال الساعات الست التالية' : 'شبه ثابت خلال الساعات الست التالية';
            final precision = orb < .5 ? 'شبه دقيق' : orb < 2 ? 'قريب من الدقة' : 'واسع نسبياً';
            aspectLines.add(
              '${planets[i].nameAr} — ${planets[j].nameAr}: ${target.$2} '
              '(${separation.toStringAsFixed(1)}°، هامش ${orb.toStringAsFixed(1)}°، $precision؛ $motion). '
              'المعنى الرمزي: ${_planetArchetype(planets[i].nameAr)} مع ${_planetArchetype(planets[j].nameAr)}؛ ${_aspectInterpretation(target.$2)}',
            );
            break;
          }
        }
      }
    }
    final evidence = [
      'الوقت UTC: ${_time.toUtc().toIso8601String()}',
      'الموقع: خط العرض ${_latitude}، خط الطول ${_longitude}.',
      'المواضع: $entries',
      'التمييز بين البرج والكوكبة: البرج الاستوائي قطاع حسابي من 30° ضمن دائرة البروج؛ أما كوكبة IAU فهي منطقة سماوية رسمية غير متساوية الحدود، ويُحدد موضع الجرم فيها بتحويل إحداثياته إلى B1875.',
      'الحركة الظاهرية خلال 24 ساعة: $motionLines',
      'منازل القمر العربية: $lunarEvidence',
      'طور القمر: ${moon?.phaseName ?? 'غير متاح'}، الإضاءة ${moon?.illuminatedFraction == null ? 'غير متاحة' : '${moon!.illuminatedFraction! * 100}%'}',
      'الاتصالات الهندسية: ${aspectLines.isEmpty ? 'لا توجد ضمن هامش 6 درجات' : aspectLines.join('؛ ')}',
      'العبورات القادمة وتفسيرها: ${_upcomingIngresses.take(12).map((e) => '${e.title} في ${e.at.toUtc().toIso8601String()}: ${_ingressInterpretation(e)}').join('؛ ')}',
      'الأبراج الاستوائية: ${_zodiac.map((s) => '${s.name}: العنصر ${s.element}، الحاكم ${s.ruler}، الموضوعات ${s.themes}، التحديات ${s.balance}').join('\n')}',
      'تنبيه منهجي: الاتصالات والعبور مواقع هندسية فلكية؛ صفات الأبراج والتأويلات التنجيمية تراث رمزي غير مثبت علمياً.',
    ].join('\n\n');
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('المساعد الفلكي', style: TextStyle(color: _gold, fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      _panel(child: const Text('ملخص آلي من البيانات المحلية المحسوبة. يشرح الظواهر والرموز التراثية ولا يقدّم تنبؤات مؤكدة بالأحداث أو الصحة أو المال أو العلاقات.', style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.6))),
      const SizedBox(height: 12),
      if (_upcomingIngresses.isNotEmpty)
        _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('العبورات القادمة', style: TextStyle(color: _gold, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ..._upcomingIngresses.take(6).map((event) => InkWell(
            onTap: () => _seekToIngress(event),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.schedule, size: 15, color: Colors.white38),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  '${event.title} · ${event.at.toLocal().toString().substring(0, 16)}\n${_ingressInterpretation(event)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.5),
                )),
                const SizedBox(width: 6),
                const Icon(Icons.play_arrow_rounded, size: 16, color: Colors.white38),
              ]),
            ),
          )),
        ])),
      const SizedBox(height: 12),
      _panel(child: Row(children: [
        const Icon(Icons.notifications_active_outlined, color: _gold),
        const SizedBox(width: 10),
        Expanded(child: Text(
          _alertsEnabled
              ? 'تنبيهات الخلفية مفعلة: $_scheduledAlertCount حدثاً مجدولاً خلال 45 يوماً.'
              : 'تنبيهات العبور غير مفعلة. استخدم رمز الجرس أعلى الشاشة لجدولة الانتقالات القادمة.',
          style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.5),
        )),
      ])),
      const SizedBox(height: 12),
      _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('اسأل المساعد المحلي', style: TextStyle(color: _gold, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(
          controller: _assistantController,
          minLines: 2,
          maxLines: 4,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'اسأل عن عبور كوكب أو اتصال أو برج...',
            hintStyle: const TextStyle(color: Colors.white38),
            filled: true,
            fillColor: Colors.white.withOpacity(.05),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _assistantBusy ? null : () => _askLocalAstronomyAssistant(evidence),
            icon: _assistantBusy
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.auto_awesome),
            label: Text(_assistantBusy ? 'جارٍ توليد الشرح محلياً…' : 'حلّل السماء وأجب'),
          ),
        ),
        if (_assistantAnswer != null) ...[
          const SizedBox(height: 10),
          Text(_assistantAnswer!, style: const TextStyle(color: Colors.white70, height: 1.8, fontSize: 12)),
        ],
        if (!NucleusService().isModelLoaded)
          const Text(
            'الشرح التوليدي غير نشط حالياً لأن النموذج المحلي غير محمّل. عند تحميله من شاشة النواة، سيستخدم هذا القسم بيانات السماء المحسوبة كأدلة.',
            style: TextStyle(color: Colors.white38, fontSize: 10, height: 1.5),
          ),
      ])),
      const SizedBox(height: 12),
      _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('بيانات السماء الحالية', style: TextStyle(color: _gold, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(entries.isEmpty ? 'لا توجد بيانات.' : entries, style: const TextStyle(color: Colors.white70, height: 1.8, fontSize: 12)),
      ])),
      const SizedBox(height: 12),
      _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('الاتصالات المرصودة الآن', style: TextStyle(color: _gold, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(aspectLines.isEmpty ? 'لا توجد اتصالات ضمن هامش 6 درجات في اللحظة المختارة.' : aspectLines.join('\n'), style: const TextStyle(color: Colors.white70, height: 1.8, fontSize: 12)),
      ])),
      _panel(child: const Text('كيف تُقرأ الاتصالات؟\nالاقتران: تقارب ظاهري في الطول الكسوفي.\nالتثليث: زاوية تقارب 120°.\nالتربيع: زاوية تقارب 90°.\nالمقابلة: زاوية تقارب 180°.\nهذه زوايا هندسية بين اتجاهات الرصد، ولا تعني تأثيراً فيزيائياً مثبتاً على حياة الإنسان.', style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.8))),
    ]);
  }

  Widget _fact(String label, String value) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('$label: $value', style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.5)));
  Widget _panel({required Widget child}) => Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: const Color(0xFF101D31), borderRadius: BorderRadius.circular(17), border: Border.all(color: Colors.white10)), child: child);
}

enum _TimelineEventKind { ingress, aspect, mansion }

class _ObservatoryTimelineEvent {
  final String title;
  final String detail;
  final DateTime at;
  final _TimelineEventKind kind;
  const _ObservatoryTimelineEvent({required this.title, required this.detail, required this.at, required this.kind});
}

class _AspectVisual {
  final String first, second;
  final int kind;
  final bool applying;
  const _AspectVisual({required this.first, required this.second, required this.kind, required this.applying});
}

class _Sign {
  final String name, english, glyph, element, ruler, themes, balance;
  const _Sign(this.name, this.english, this.glyph, this.element, this.ruler, this.themes, this.balance);
}

class _SpherePainter extends CustomPainter {
  final Color color;
  final bool saturn;
  final bool moon;
  final bool moonWaxing;
  final double phase;
  const _SpherePainter({required this.color, required this.saturn, required this.moon, required this.moonWaxing, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * .39;
    if (saturn) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(-.28);
      final ring = Paint()..color = const Color(0xB9D9C69D)..style = PaintingStyle.stroke..strokeWidth = 7;
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 3.0, height: r * .9), ring);
      canvas.restore();
    }
    canvas.drawCircle(c, r * 1.2, Paint()..color = color.withOpacity(.13)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));
    canvas.drawCircle(c, r, Paint()..shader = RadialGradient(
      center: const Alignment(-.35, -.38),
      radius: 1.2,
      colors: [Color.lerp(color, Colors.white, .48)!, color, Color.lerp(color, const Color(0xFF02050B), .88)!],
      stops: const [0, .48, 1],
    ).createShader(Rect.fromCircle(center: c, radius: r)));
    if (moon) {
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
      final illumination = phase.clamp(0.0, 1.0).toDouble();
      final shadowOffset = (moonWaxing ? -1.0 : 1.0) * 2 * illumination * r;
      canvas.drawCircle(c.translate(shadowOffset, 0), r, Paint()..color = const Color(0xFF111722).withOpacity(.94));
      canvas.restore();
    }
    final bands = Paint()..color = Colors.white.withOpacity(.09)..strokeWidth = 2;
    for (var i = -2; i <= 2; i++) {
      final y = c.dy + i * r * .27;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r * .91), math.pi, math.pi, false, bands..style = PaintingStyle.stroke);
      canvas.drawLine(Offset(c.dx - r * .6, y), Offset(c.dx + r * .6, y), bands..style = PaintingStyle.stroke);
    }
    canvas.drawCircle(c.translate(-r * .32, -r * .32), r * .11, Paint()..color = Colors.white.withOpacity(.18)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawCircle(c, r, Paint()..color = Colors.white24..style = PaintingStyle.stroke..strokeWidth = .6);
  }

  @override
  bool shouldRepaint(covariant _SpherePainter old) => old.color != color || old.phase != phase || old.saturn != saturn || old.moon != moon || old.moonWaxing != moonWaxing;
}

class _OrbitAspectPainter extends CustomPainter {
  final Map<String, double> longitudes;
  final List<_AspectVisual> aspects;
  final Map<String, List<double>> trails;
  const _OrbitAspectPainter({required this.longitudes, required this.aspects, required this.trails});
  static const colors = <Color>[Color(0xFFE7C985), Color(0xFF73C8E8), Color(0xFFE68B78), Color(0xFF91C99A), Color(0xFFB69AE8)];
  static const planetColors = <String, Color>{
    'sun': Color(0xFFFFC45C), 'moon': Color(0xFFDCE4F2), 'mercury': Color(0xFFAAA9A2),
    'venus': Color(0xFFE4C58B), 'mars': Color(0xFFC65D45), 'jupiter': Color(0xFFD9A878), 'saturn': Color(0xFFC9B48A),
  };
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width * .42, size.height * .42);
    for (var i = 1; i <= 4; i++) {
      canvas.drawCircle(center, radius * i / 4, Paint()..color = Colors.white.withOpacity(.10)..style = PaintingStyle.stroke..strokeWidth = .7);
    }
    canvas.drawCircle(center, 8, Paint()..color = planetColors['sun']!);
    final points = <String, Offset>{};
    final entries = longitudes.entries.toList();
    for (var i = 0; i < entries.length; i++) {
      final e = entries[i];
      final angle = (e.value - 90) * math.pi / 180;
      final orbit = radius * (.36 + (i % 4) * .16);
      points[e.key] = Offset(center.dx + math.cos(angle) * orbit, center.dy + math.sin(angle) * orbit);
    }
    for (var i = 0; i < entries.length; i++) {
      final e = entries[i];
      final samples = trails[e.key] ?? const <double>[];
      if (samples.length < 2) continue;
      final orbit = radius * (.36 + (i % 4) * .16);
      final path = Path();
      for (var j = 0; j < samples.length; j++) {
        final angle = (samples[j] - 90) * math.pi / 180;
        final point = Offset(center.dx + math.cos(angle) * orbit, center.dy + math.sin(angle) * orbit);
        if (j == 0) { path.moveTo(point.dx, point.dy); } else { path.lineTo(point.dx, point.dy); }
      }
      canvas.drawPath(path, Paint()..color = (planetColors[e.key] ?? Colors.white).withOpacity(.28)..style = PaintingStyle.stroke..strokeWidth = 1.4..strokeCap = StrokeCap.round);
    }
    for (final a in aspects) {
      final p = points[a.first], q = points[a.second];
      if (p != null && q != null) canvas.drawLine(p, q, Paint()..color = colors[a.kind].withOpacity(a.applying ? .95 : .38)..strokeWidth = a.applying ? 1.8 : 1.0);
    }
    for (final e in points.entries) {
      final color = planetColors[e.key] ?? Colors.white;
      canvas.drawCircle(e.value, 5, Paint()..color = color);
      final label = switch (e.key) {'sun' => 'شمس', 'moon' => 'قمر', 'mercury' => 'عطارد', 'venus' => 'زهرة', 'mars' => 'مريخ', 'jupiter' => 'مشتري', 'saturn' => 'زحل', _ => e.key};
      final tp = TextPainter(text: TextSpan(text: label, style: const TextStyle(color: Colors.white70, fontSize: 9)), textDirection: TextDirection.rtl)..layout(maxWidth: 40);
      tp.paint(canvas, e.value + const Offset(7, -7));
    }
  }
  @override
  bool shouldRepaint(covariant _OrbitAspectPainter old) => old.longitudes.toString() != longitudes.toString() || old.aspects.toString() != aspects.toString() || old.trails.toString() != trails.toString();
}

const _constellationPatterns = <String, List<(String, String)>>{
  'الحمل': [('beta_ari', 'gamma_ari'), ('gamma_ari', 'hamal')],
  'الثور': [('maia', 'electra'), ('aldebaran', 'elnath')],
  'الجوزاء': [('castor', 'pollux'), ('pollux', 'gamma_gem'), ('gamma_gem', 'xi_gem')],
  'السرطان': [('acubens', 'asellus_borealis'), ('asellus_borealis', 'asellus_australis'), ('asellus_australis', 'praesepe')],
  'الجبار': [('betelgeuse', 'bellatrix'), ('betelgeuse', 'alnilam'), ('bellatrix', 'mintaka'), ('alnilam', 'alnitak'), ('alnilam', 'rigel'), ('alnitak', 'saiph'), ('rigel', 'saiph')],
  'الدب الأكبر': [('dubhe', 'merak'), ('dubhe', 'megrez'), ('megrez', 'alioth'), ('alioth', 'mizar'), ('mizar', 'alkaid'), ('merak', 'phecda'), ('phecda', 'megrez')],
  'ذات الكرسي': [('schedar', 'caph'), ('caph', 'gamma_cas'), ('gamma_cas', 'ruchbah'), ('ruchbah', 'segin')],
  'التوأمان': [('castor', 'pollux')],
  'الأسد': [('regulus', 'algieba'), ('algieba', 'delta_leo'), ('delta_leo', 'denebola'), ('epsilon_leo', 'omicron_leo')],
  'العذراء': [('zavijava', 'zaniah'), ('zaniah', 'porrima'), ('porrima', 'spica'), ('spica', 'vindemiatrix')],
  'الميزان': [('alpha_lib', 'beta_lib')],
  'العقرب': [('acrab', 'dschubba'), ('dschubba', 'antares'), ('antares', 'sargas'), ('sargas', 'shaula'), ('shaula', 'lesath')],
  'القوس': [('kaus_australis', 'nunki'), ('nunki', 'ascella')],
  'الجدي': [('dabih', 'deneb_algedi')],
  'الدلو': [('sadalmelik', 'sadalsuud'), ('sadalsuud', 'sadachbia'), ('sadachbia', 'skat')],
  'الحوت': [('alrescha', 'beta_psc'), ('beta_psc', 'gamma_psc'), ('gamma_psc', 'iota_psc')],
  'العقاب': [('alshain', 'altair'), ('altair', 'tarazed')],
  'القيثارة': [('vega', 'sheliak'), ('sheliak', 'sulafat')],
};

class _ConstellationSkyPainter extends CustomPainter {
  final List<CelestialBody> stars;
  final List<CelestialBody> bodies;
  final List<CelestialBody> moonTrack;
  final List<int?> moonTrackMansionIndices;
  final Map<String, List<CelestialBody>> skyTrajectories;
  final int? currentMansionIndex;
  final double epochYear;
  final String? selectedBodyId;
  final String? selectedConstellation;
  final bool showBoundaries, showFigures, showLabels, showMansionAnchors;

  const _ConstellationSkyPainter({
    required this.stars, required this.bodies, required this.moonTrack,
    required this.moonTrackMansionIndices, required this.skyTrajectories,
    required this.currentMansionIndex,
    required this.epochYear, required this.selectedBodyId,
    required this.selectedConstellation,
    required this.showBoundaries, required this.showFigures,
    required this.showLabels, required this.showMansionAnchors,
  });

  Offset _project(double ra, double dec, Size size) {
    final normalizedRa = (ra % (2 * math.pi) + 2 * math.pi) % (2 * math.pi);
    return Offset(size.width * (1 - normalizedRa / (2 * math.pi)),
      size.height * (.5 - dec / math.pi));
  }

  Offset _bodyPoint(CelestialBody body, Size size) {
    final p = precess.position(body.rightAscensionRadians,
      body.declinationRadians, epochYear, 2000.0, 0, 0);
    return _project(p.ra, p.dec, size);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF091426));
    final points = <String, Offset>{};
    for (final star in stars) points[star.id] = _bodyPoint(star, size);

    const trailColors = <String, Color>{
      'sun': Color(0xFFFFC45C), 'mercury': Color(0xFFAAA9A2),
      'venus': Color(0xFFE4C58B), 'mars': Color(0xFFC65D45),
      'jupiter': Color(0xFFD9A878), 'saturn': Color(0xFFC9B48A),
    };
    for (final entry in skyTrajectories.entries) {
      final samples = entry.value;
      if (samples.length < 2) continue;
      final trail = Path();
      var drawing = false;
      Offset? previous;
      for (final sample in samples) {
        final point = _bodyPoint(sample, size);
        if (previous == null || (previous.dx - point.dx).abs() > size.width / 2) {
          trail.moveTo(point.dx, point.dy);
          drawing = true;
        } else if (drawing) {
          trail.lineTo(point.dx, point.dy);
        }
        previous = point;
      }
      canvas.drawPath(trail, Paint()
        ..color = (trailColors[entry.key] ?? Colors.white).withOpacity(.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round);
    }

    if (showBoundaries) {
      final boundaryPaint = Paint()..color = const Color(0xFF8EA2BF).withOpacity(.22)..style = PaintingStyle.stroke..strokeWidth = .55;
      for (final boundary in iauConstellationBoundaries) {
        for (var i = 1; i < boundary.points.length; i++) {
          final a = boundary.points[i - 1], b = boundary.points[i];
          final p = Offset(size.width * (1 - a.$1 / 24), size.height * (.5 - a.$2 / 180));
          final q = Offset(size.width * (1 - b.$1 / 24), size.height * (.5 - b.$2 / 180));
          if ((p.dx - q.dx).abs() > size.width / 2) {
            if (p.dx < q.dx) {
              canvas.drawLine(p, Offset(q.dx - size.width, q.dy), boundaryPaint);
              canvas.drawLine(Offset(p.dx + size.width, p.dy), q, boundaryPaint);
            } else {
              canvas.drawLine(p, Offset(q.dx + size.width, q.dy), boundaryPaint);
              canvas.drawLine(Offset(p.dx - size.width, p.dy), q, boundaryPaint);
            }
          } else { canvas.drawLine(p, q, boundaryPaint); }
        }
      }
    }

    if (moonTrack.length > 1) {
      final path = Path();
      for (var i = 0; i < moonTrack.length; i++) {
        final p = _bodyPoint(moonTrack[i], size);
        if (i == 0 || (p.dx - _bodyPoint(moonTrack[i - 1], size).dx).abs() > size.width / 2) {
          path.moveTo(p.dx, p.dy);
        } else { path.lineTo(p.dx, p.dy); }
      }
      canvas.drawPath(path, Paint()..color = const Color(0xFF72BFE8).withOpacity(.85)..style = PaintingStyle.stroke..strokeWidth = 2.1..strokeCap = StrokeCap.round);
      for (var i = 0; i < moonTrack.length; i += 2) {
        final p = _bodyPoint(moonTrack[i], size);
        canvas.drawCircle(p, 2.5, Paint()..color = const Color(0xFF72BFE8));
      }
      for (var i = 0; i < moonTrack.length; i++) {
        final p = _bodyPoint(moonTrack[i], size);
        canvas.drawCircle(p, 3.1, Paint()..color = const Color(0xFF72BFE8));
        final station = i < moonTrackMansionIndices.length ? moonTrackMansionIndices[i] : null;
        final previousStation = i > 0 && i - 1 < moonTrackMansionIndices.length ? moonTrackMansionIndices[i - 1] : null;
        if (station != null && (i == 0 || station != previousStation)) {
          final labelText = '${station + 1}';
          final label = TextPainter(
            text: TextSpan(text: labelText, style: const TextStyle(color: Color(0xFFBDEBFF), fontSize: 8, fontWeight: FontWeight.bold)),
            textDirection: TextDirection.ltr,
          )..layout();
          label.paint(canvas, p + const Offset(4, -11));
        }
      }
      final currentMoon = bodies.where((b) => b.id == 'moon');
      if (currentMoon.isNotEmpty) {
        final p = _bodyPoint(currentMoon.first, size);
        canvas.drawCircle(p, 8, Paint()..color = const Color(0xFF72BFE8).withOpacity(.18));
        canvas.drawCircle(p, 5, Paint()..color = const Color(0xFF72BFE8)..style = PaintingStyle.stroke..strokeWidth = 1.6);
        if (currentMansionIndex != null) {
          final currentLabel = TextPainter(
            text: TextSpan(text: 'م${currentMansionIndex! + 1}', style: const TextStyle(color: Color(0xFFBDEBFF), fontSize: 9, fontWeight: FontWeight.bold)),
            textDirection: TextDirection.rtl,
          )..layout();
          currentLabel.paint(canvas, p + const Offset(9, 5));
        }
      }
    }

    if (showFigures) {
      for (final entry in _constellationPatterns.entries) {
        for (final segment in entry.value) {
          final a = points[segment.$1], b = points[segment.$2];
          if (a != null && b != null) {
            final selected = entry.key == selectedConstellation;
            canvas.drawLine(a, b, Paint()
              ..color = selected ? const Color(0xFFFFD27A) : const Color(0xFF6D86A8).withOpacity(.65)
              ..strokeWidth = selected ? 2.8 : 1
              ..strokeCap = StrokeCap.round);
          }
        }
      }
    }

    final stationAnchors = showMansionAnchors
      ? arabicLunarMansions.expand((m) => m.anchorStarIds).toSet() : <String>{};
    for (final star in stars) {
      final p = points[star.id]!;
      final radius = (4.2 - star.magnitude * .55).clamp(1.1, 4.5).toDouble();
      canvas.drawCircle(p, radius + 2, Paint()..color = star.color.withOpacity(.12)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      canvas.drawCircle(p, radius, Paint()..color = star.color);
      if (stationAnchors.contains(star.id)) {
        canvas.drawCircle(p, radius + 4, Paint()..color = const Color(0xFFE7C985)..style = PaintingStyle.stroke..strokeWidth = .8);
      }
      if (showLabels && (star.magnitude <= 2.25 || stationAnchors.contains(star.id))) {
        final label = TextPainter(text: TextSpan(text: star.nameAr, style: TextStyle(color: stationAnchors.contains(star.id) ? const Color(0xFFE7C985) : const Color(0xFF9EADC3), fontSize: 7)), textDirection: TextDirection.rtl)..layout(maxWidth: 58);
        label.paint(canvas, p + const Offset(4, 3));
      }
    }

    for (final body in bodies.where((b) => b.kind != CelestialKind.star)) {
      final p = _bodyPoint(body, size);
      final color = body.id == 'moon' ? const Color(0xFF72BFE8) : body.color;
      canvas.drawCircle(p, body.id == selectedBodyId ? 10 : 6.5, Paint()..color = color.withOpacity(.2));
      canvas.drawCircle(p, body.id == selectedBodyId ? 6 : 4, Paint()..color = color);
      if (showLabels) {
        final label = TextPainter(text: TextSpan(text: body.nameAr, style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)), textDirection: TextDirection.rtl)..layout(maxWidth: 55);
        label.paint(canvas, p + const Offset(5, -10));
      }
    }

    if (showLabels) {
      for (final entry in _constellationPatterns.entries) {
        final ids = entry.value.map((segment) => segment.$1).where(points.containsKey).toList();
        if (ids.isEmpty) continue;
        final label = TextPainter(text: TextSpan(text: entry.key, style: const TextStyle(color: Color(0xFFB8C7DC), fontSize: 9)), textDirection: TextDirection.rtl)..layout(maxWidth: 65);
        label.paint(canvas, points[ids.first]! + const Offset(4, 4));
      }
    }

    if (selectedBodyId != null) {
      final selected = bodies.where((b) => b.id == selectedBodyId);
      if (selected.isNotEmpty) {
        final p = _bodyPoint(selected.first, size);
        canvas.drawCircle(p, 13, Paint()..color = const Color(0xFFE7C985)..style = PaintingStyle.stroke..strokeWidth = 1.3);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ConstellationSkyPainter old) =>
    old.stars != stars || old.bodies != bodies || old.moonTrack != moonTrack || old.moonTrackMansionIndices != moonTrackMansionIndices || old.skyTrajectories != skyTrajectories || old.currentMansionIndex != currentMansionIndex ||
    old.epochYear != epochYear || old.selectedBodyId != selectedBodyId || old.selectedConstellation != selectedConstellation ||
    old.showBoundaries != showBoundaries || old.showFigures != showFigures ||
    old.showLabels != showLabels || old.showMansionAnchors != showMansionAnchors;
}

class _SkyLegend extends StatelessWidget {
  final Color color;
  final String label;
  const _SkyLegend({required this.color, required this.label});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(color: Colors.white54, fontSize: 9)),
  ]);
}

class _ZodiacWheelPainter extends CustomPainter {
  final int selected;
  const _ZodiacWheelPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) * .46;
    for (var i = 0; i < 12; i++) {
      final start = -math.pi / 2 + i * math.pi / 6;
      final rect = Rect.fromCircle(center: c, radius: r);
      final sectorPaint = Paint()..color = i == selected ? const Color(0xFF8D7442).withOpacity(.6) : const Color(0xFF23334A);
      sectorPaint.style = PaintingStyle.fill;
      canvas.drawArc(rect, start, math.pi / 6, true, sectorPaint);
      final a = start + math.pi / 12;
      final tp = TextPainter(text: TextSpan(text: _zodiac[i].glyph, style: TextStyle(fontSize: 21, color: i == selected ? const Color(0xFFFFE1A0) : Colors.white70)), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset(c.dx + math.cos(a) * r * .72 - tp.width / 2, c.dy + math.sin(a) * r * .72 - tp.height / 2));
    }
    canvas.drawCircle(c, r * .43, Paint()..color = const Color(0xFF0C192B)..style = PaintingStyle.fill);
    canvas.drawCircle(c, r * .43, Paint()..color = const Color(0xFFB99A5B)..style = PaintingStyle.stroke..strokeWidth = 1);
    final center = TextPainter(text: const TextSpan(text: 'دائرة\nالبروج', style: TextStyle(color: Color(0xFFE7C985), fontSize: 17, height: 1.4)), textDirection: TextDirection.rtl, textAlign: TextAlign.center)..layout();
    center.paint(canvas, Offset(c.dx - center.width / 2, c.dy - center.height / 2));
  }

  @override
  bool shouldRepaint(covariant _ZodiacWheelPainter old) => old.selected != selected;
}
