import 'dart:convert';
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
    final time=utc.year.toString().padLeft(4,'0')+'-'+months[utc.month-1]+'-'+
      utc.day.toString().padLeft(2,'0')+' '+utc.hour.toString().padLeft(2,'0')+':'+
      utc.minute.toString().padLeft(2,'0')+':'+utc.second.toString().padLeft(2,'0');
    final topocentric=latitude!=null&&longitude!=null;
    final params=<String,String>{
      'format':'json','COMMAND':"'"+id+"'",'OBJ_DATA':'NO','MAKE_EPHEM':'YES',
      'EPHEM_TYPE':'OBSERVER','CENTER':topocentric?"'coord'":"'500@399'",
      'TLIST':"'"+time+"'",
      'TLIST_TYPE':'CAL','TIME_TYPE':'UT','TIME_DIGITS':'SECONDS',
      'ANG_FORMAT':'DEG','RANGE_UNITS':'AU','CSV_FORMAT':'YES',
      'QUANTITIES':"'2,4,7,9,10,20,23,24,29'",
      if(topocentric)'SITE_COORD':"'${longitude!.toStringAsFixed(6)},${latitude!.toStringAsFixed(6)},${(altitudeMeters/1000).toStringAsFixed(3)}'",
    };
    final uri=Uri.https('ssd.jpl.nasa.gov','/api/horizons.api',params);
    final response=await http.get(uri).timeout(const Duration(seconds:25));
    if(response.statusCode!=200)throw Exception('JPL HTTP ${response.statusCode}');
    final payload=jsonDecode(response.body) as Map<String,dynamic>;
    if(payload['error']!=null)throw Exception(payload['error'].toString());
    final text=payload['result']?.toString()??'';
    final start=text.indexOf('$$SOE'),end=text.indexOf('$$EOE');
    if(start<0||end<=start)throw Exception('JPL لم يُرجع صف الرصد لـ '+name);
    final rows=text.substring(start+5,end).trim().split(RegExp(r'\r?\n')).where((s)=>s.trim().isNotEmpty);
    if(rows.isEmpty)throw Exception('لا توجد بيانات رصد لـ '+name);
    final fields=rows.first.split(',').map((s)=>s.trim().replaceAll('"','')).toList();
    if(fields.length<15)throw Exception('تنسيق CSV غير مكتمل لـ '+name+' ('+fields.length.toString()+')');
    double number(int i){
      final value=fields[i].replaceAll('*','').trim();
      return double.tryParse(value)??double.nan;
    }
    return JplObserverPosition(
      name:name,raDegrees:number(1),declination:number(2),
      azimuth:number(3),elevation:number(4),magnitude:number(6),
      illuminatedPercent:number(8),rangeAu:number(9),
      solarElongation:number(11),phaseAngle:number(13),
      constellation:fields[14],epochUtc:utc,topocentric:topocentric,
    );
  }
}
class JplObserverPosition{
  const JplObserverPosition({required this.name,required this.raDegrees,
    required this.declination,required this.azimuth,required this.elevation,
    required this.magnitude,required this.illuminatedPercent,required this.rangeAu,
    required this.solarElongation,required this.phaseAngle,required this.constellation,
    required this.epochUtc,required this.topocentric});
  final String name,constellation;
  final double raDegrees,declination,azimuth,elevation,magnitude,
    illuminatedPercent,rangeAu,solarElongation,phaseAngle;
  final DateTime epochUtc;
  final bool topocentric;
}
