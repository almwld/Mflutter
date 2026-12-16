import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class PrayerCountdownCard extends StatefulWidget {
  const PrayerCountdownCard({super.key});
  @override State<PrayerCountdownCard> createState()=>_PrayerCountdownCardState();
}
class _PrayerCountdownCardState extends State<PrayerCountdownCard> {
  static const labels={'Fajr':'الفجر','Dhuhr':'الظهر','Asr':'العصر','Maghrib':'المغرب','Isha':'العشاء'};
  Map<String,dynamic>? timings;String? error;bool loading=false;Timer? ticker;
  @override void initState(){super.initState();load();ticker=Timer.periodic(const Duration(seconds:1),(_){if(mounted)setState((){});});}
  Future<void> load()async{
    setState(()=>loading=true);
    try{
      var permission=await Geolocator.checkPermission();
      if(permission==LocationPermission.denied)permission=await Geolocator.requestPermission();
      if(permission==LocationPermission.denied||permission==LocationPermission.deniedForever)throw Exception('اسمح بالموقع لعرض الصلاة القادمة.');
      final p=await Geolocator.getCurrentPosition();
      final d=DateTime.now();
      final uri=Uri.https('api.aladhan.com','/v1/timings/'+d.day.toString()+'-'+d.month.toString()+'-'+d.year.toString(),{'latitude':p.latitude.toString(),'longitude':p.longitude.toString(),'method':'4'});
      final r=await http.get(uri).timeout(const Duration(seconds:20));final j=jsonDecode(r.body);
      if(r.statusCode!=200||j['code']!=200)throw Exception('تعذر جلب مواقيت الصلاة.');
      if(mounted)setState(()=>{timings=Map<String,dynamic>.from(j['data']['timings']),error=null});
      final map=Map<String,dynamic>.from(j['data']['timings']);
      final now=DateTime.now();
      String nextName='الفجر',nextTime=(map['Fajr']??'--:--').toString().split(' ').first;
      DateTime? nextAt;
      for(final entry in labels.entries){
        final bits=(map[entry.key]??'').toString().split(' ').first.split(':');
        if(bits.length<2)continue;
        final h=int.tryParse(bits[0]),m=int.tryParse(bits[1]);if(h==null||m==null)continue;
        final candidate=DateTime(now.year,now.month,now.day,h,m);
        if(candidate.isAfter(now)&&(nextAt==null||candidate.isBefore(nextAt!))){nextAt=candidate;nextName=entry.value;nextTime=bits[0].padLeft(2,'0')+':'+bits[1].padLeft(2,'0');}
      }
      if(nextAt==null){nextName='الفجر';}
      await HomeWidget.saveWidgetData<String>('prayer_widget_title','الصلاة القادمة');
      await HomeWidget.saveWidgetData<String>('prayer_widget_name',nextName);
      await HomeWidget.saveWidgetData<String>('prayer_widget_time',nextTime);
      await HomeWidget.saveWidgetData<String>('prayer_widget_date',now.day.toString()+'/'+now.month.toString()+'/'+now.year.toString());
      await HomeWidget.updateWidget(name:'PrayerTimesWidgetProvider');
    }catch(e){if(mounted)setState(()=>error=e.toString());}
    finally{if(mounted)setState(()=>loading=false);}
  }
  @override void dispose(){ticker?.cancel();super.dispose();}
  @override Widget build(BuildContext c){
    String nextName='';DateTime? nextAt;final now=DateTime.now();
    if(timings!=null){
      for(final e in labels.entries){
        final raw=(timings![e.key]??'').toString().split(' ').first.split(':');
        if(raw.length<2)continue;
        final h=int.tryParse(raw[0]),m=int.tryParse(raw[1]);if(h==null||m==null)continue;
        final candidate=DateTime(now.year,now.month,now.day,h,m);
        if(candidate.isAfter(now)&&(nextAt==null||candidate.isBefore(nextAt!))){nextAt=candidate;nextName=e.value;}
      }
      if(nextAt==null){final raw=(timings!['Fajr']??'05:00').toString().split(' ').first.split(':');final h=int.tryParse(raw[0])??5,m=int.tryParse(raw[1])??0;nextAt=DateTime(now.year,now.month,now.day+1,h,m);nextName='الفجر';}
    }
    final remaining=nextAt?.difference(now);
    final countdown=remaining==null?'--:--:--':remaining.inHours.toString().padLeft(2,'0')+':'+(remaining.inMinutes%60).toString().padLeft(2,'0')+':'+(remaining.inSeconds%60).toString().padLeft(2,'0');
    return Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      const Text('الصلاة القادمة',style:TextStyle(fontWeight:FontWeight.bold)),
      if(loading)const LinearProgressIndicator(),
      if(error!=null)Text(error!),
      Text(nextName.isEmpty?'حدد موقعك لعرض الصلاة القادمة':nextName,textAlign:TextAlign.center,style:Theme.of(c).textTheme.titleLarge),
      Text(countdown,textAlign:TextAlign.center,style:Theme.of(c).textTheme.headlineMedium),
      Text(nextAt==null?'':nextAt!.hour.toString().padLeft(2,'0')+':'+nextAt!.minute.toString().padLeft(2,'0'),textAlign:TextAlign.center),
      TextButton.icon(onPressed:loading?null:load,icon:const Icon(Icons.refresh),label:const Text('تحديث المواقيت')),
    ])));
  }
}
