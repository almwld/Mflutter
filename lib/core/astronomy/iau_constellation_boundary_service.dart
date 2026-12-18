import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// J2000 IAU constellation borders derived from the Davenhall/Leggett VI/49
/// boundary catalogue through the BSD-3-Clause d3-celestial data project.
class IauConstellationBoundaryService {
  static Future<List<List<Offset>>>? _cached;
  Future<List<List<Offset>>> load() async {
    final pending=_cached ??= _fetch();
    try{return await pending;}catch(_){_cached=null;rethrow;}
  }

  Future<List<List<Offset>>> _fetch() async {
    const cacheKey='iau_constellation_borders_j2000_v1';
    final preferences=await SharedPreferences.getInstance();
    final cached=preferences.getString(cacheKey);
    if(cached!=null){
      try{return _parse(cached);}catch(_){await preferences.remove(cacheKey);}
    }
    final uri=Uri.parse('https://raw.githubusercontent.com/dieghernan/celestial_data/main/data/constellations.borders.min.geojson');
    final response=await http.get(uri).timeout(const Duration(seconds:20));
    if(response.statusCode!=200)throw Exception('تعذر تحميل حدود الكوكبات ('+response.statusCode.toString()+')');
    await preferences.setString(cacheKey,response.body);
    return _parse(response.body);
  }

  List<List<Offset>> _parse(String source) {
    final root=jsonDecode(source) as Map<String,dynamic>;
    final features=(root['features'] as List<dynamic>? ?? const []);
    final lines=<List<Offset>>[];
    for(final raw in features){
      final feature=raw as Map<String,dynamic>;
      final geometry=feature['geometry'] as Map<String,dynamic>?;
      if(geometry==null)continue;
      final type=geometry['type']?.toString();
      final coordinates=geometry['coordinates'];
      final groups=<dynamic>[];
      if(type=='MultiLineString'&&coordinates is List)groups.addAll(coordinates);
      if(type=='LineString'&&coordinates is List)groups.add(coordinates);
      for(final group in groups){
        if(group is! List)continue;
        var segment=<Offset>[];
        double? previousX;
        for(final rawPoint in group){
          if(rawPoint is! List||rawPoint.length<2)continue;
          final lon=(rawPoint[0] as num).toDouble();
          final lat=(rawPoint[1] as num).toDouble();
          final x=((lon%360)+360)%360/360;
          final y=(90-lat)/180;
          if(previousX!=null&&(x-previousX).abs()>.5){
            if(segment.length>1)lines.add(segment);
            segment=<Offset>[];
          }
          segment.add(Offset(x,y));
          previousX=x;
        }
        if(segment.length>1)lines.add(segment);
      }
    }
    return lines;
  }
}
