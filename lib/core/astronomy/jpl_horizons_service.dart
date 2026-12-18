import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;

/// NASA/JPL Horizons observer-table client for a single UTC instant.
class JplHorizonsService {
  static const _targets=<String,String>{
    'الشمس':'10','القمر':'301','عطارد':'199','الزهرة':'299','المريخ':'499',
    'المشتري':'599','زحل':'699','أورانوس':'799','نبتون':'899',
  };

  Future<Map<String,JplObserverPosition>> fetch(
    DateTime instant,{double? latitude,double? longitude,double altitudeMeters=0}
  ) async {
    final results=await Future.wait(_targets.entries.map((entry)=>_fetchOne(
      entry.key,entry.value,instant,latitude,longitude,altitudeMeters)));
    return Map<String,JplObserverPosition>.fromEntries(results.map((p)=>MapEntry(p.name,p)));
  }

  Future<JplObserverPosition> _fetchOne(String name,String id,DateTime instant,
    double? latitude,double? longitude,double altitudeMeters) async {
    final utc=instant.toUtc();
    const months=<String>['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    String formatTime(DateTime value)=>value.year.toString().padLeft(4,'0')+'-'+months[value.month-1]+'-'+
      value.day.toString().padLeft(2,'0')+' '+value.hour.toString().padLeft(2,'0')+':'+
      value.minute.toString().padLeft(2,'0')+':'+value.second.toString().padLeft(2,'0');
    final previous=utc.subtract(const Duration(days:1));
    final timeList="'"+formatTime(previous)+"' '"+formatTime(utc)+"'";
    final topocentric=latitude!=null&&longitude!=null;
    final params=<String,String>{
      'format':'json','COMMAND':"'"+id+"'",'OBJ_DATA':'NO','MAKE_EPHEM':'YES',
      'EPHEM_TYPE':'OBSERVER','CENTER':topocentric?"'coord'":"'500@399'",
      'TLIST':timeList,
      'TLIST_TYPE':'CAL','TIME_TYPE':'UT','TIME_DIGITS':'SECONDS',
      'ANG_FORMAT':'DEG','RANGE_UNITS':'AU','CSV_FORMAT':'YES',
      'QUANTITIES':"'2,4,7,9,10,20,23,24,29'",
      if(latitude!=null&&longitude!=null)'SITE_COORD':"'${longitude.toStringAsFixed(6)},${latitude.toStringAsFixed(6)},${(altitudeMeters/1000).toStringAsFixed(3)}'",
    };
    final uri=Uri.https('ssd.jpl.nasa.gov','/api/horizons.api',params);
    final response=await http.get(uri).timeout(const Duration(seconds:25));
    if(response.statusCode!=200)throw Exception('JPL HTTP ${response.statusCode}');
    final payload=jsonDecode(response.body) as Map<String,dynamic>;
    if(payload['error']!=null)throw Exception(payload['error'].toString());
    final signature=payload['signature'];
    if(signature is! Map||signature['version']==null)throw Exception('استجابة JPL لا تحتوي توقيع إصدار صالحاً.');
    final text=payload['result']?.toString()??'';
    final start=text.indexOf(r'$$SOE'),end=text.indexOf(r'$$EOE');
    if(start<0||end<=start)throw Exception('JPL لم يُرجع صف الرصد لـ '+name);
    final rows=text.substring(start+5,end).trim().split(RegExp(r'\r?\n')).where((s)=>s.trim().isNotEmpty).toList();
    if(rows.length<2)throw Exception('JPL لم يُرجع موضعين زمنيين لحساب الحركة لـ '+name);
    final previousFields=rows.first.split(',').map((s)=>s.trim().replaceAll('"','')).toList();
    final fields=rows.last.split(',').map((s)=>s.trim().replaceAll('"','')).toList();
    if(fields.length<15||previousFields.length<3)throw Exception('تنسيق CSV غير مكتمل لـ '+name);
    double number(List<String> row,int i){
      final value=row[i].replaceAll('*','').trim();
      return double.tryParse(value)??double.nan;
    }
    final previousLongitude=_eclipticLongitude(number(previousFields,1),number(previousFields,2));
    final currentLongitude=_eclipticLongitude(number(fields,1),number(fields,2));
    final delta=(currentLongitude-previousLongitude+540)%360-180;
    return JplObserverPosition(
      name:name,raDegrees:number(fields,1),declination:number(fields,2),
      azimuth:number(fields,3),elevation:number(fields,4),magnitude:number(fields,6),
      illuminatedPercent:number(fields,8),rangeAu:number(fields,9),
      solarElongation:number(fields,11),phaseAngle:number(fields,13),
      constellation:fields[14],retrograde:delta<0,epochUtc:utc,topocentric:topocentric,
    );
  }
}
double _eclipticLongitude(double raDegrees,double decDegrees){
  if(!raDegrees.isFinite||!decDegrees.isFinite)return double.nan;
  const epsilon=23.439291;
  final ra=raDegrees*math.pi/180,dec=decDegrees*math.pi/180,obliquity=epsilon*math.pi/180;
  final longitude=math.atan2(math.sin(ra)*math.cos(obliquity)+math.tan(dec)*math.sin(obliquity),math.cos(ra))*180/math.pi;
  return (longitude%360+360)%360;
}

class JplObserverPosition{
  const JplObserverPosition({required this.name,required this.raDegrees,
    required this.declination,required this.azimuth,required this.elevation,
    required this.magnitude,required this.illuminatedPercent,required this.rangeAu,
    required this.solarElongation,required this.phaseAngle,required this.constellation,
    required this.epochUtc,required this.topocentric,required this.retrograde});
  final String name,constellation;
  final double raDegrees,declination,azimuth,elevation,magnitude,
    illuminatedPercent,rangeAu,solarElongation,phaseAngle;
  final DateTime epochUtc;
  final bool topocentric,retrograde;
}
