import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/hijri_service.dart';
import 'quran_screen.dart';
import 'divine_names_screen.dart';
import 'islamic_extended_screens.dart';
import 'prayer_countdown_card.dart';

class IslamicHubScreen extends StatelessWidget {
 const IslamicHubScreen({super.key});
 @override Widget build(BuildContext context){
  final items=< (String,IconData,Widget)>[
   ('القرآن والمصحف',Icons.menu_book,const QuranScreen()),
   ('مواقيت الصلاة',Icons.schedule,const PrayerPage()),
   ('الأذكار والأدعية',Icons.volunteer_activism,const DhikrPage()),
   ('أسماء الله الحسنى',Icons.auto_awesome,const DivineNamesScreen()),
   ('المسبحة الإلكترونية',Icons.radio_button_checked,const TasbihPage()),
   ('القبلة والمساجد',Icons.explore,const QiblaPage()),
   ('التقويم الهجري',Icons.calendar_month,const HijriPage()),
   ('حاسبة الزكاة',Icons.calculate,const ZakatPage()),
   ('متابعة العبادات',Icons.check_circle,const WorshipPage()),
   ('الأحاديث النبوية',Icons.menu_book,const HadithPage()),
   ('بوصلة القبلة الحية',Icons.explore,const LiveQiblaCompassScreen()),
   ('إمساكية رمضان',Icons.nightlight_round,const RamadanTimetableScreen()),
   ('المكتبة الإسلامية والسيرة',Icons.library_books,const IslamicLibraryScreen()),
   ('الأذان والتنبيهات',Icons.notifications_active,const IslamicReminderSettingsScreen()),
  ];
  return Scaffold(appBar:AppBar(title:const Text('رفيقي الإسلامي')),body:ListView(padding:const EdgeInsets.all(16),children:[
   Card(child:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('يومك مع الله',style:TextStyle(fontSize:25,fontWeight:FontWeight.bold)),
    Text(HijriService.getCurrentHijriDate(),style:const TextStyle(fontSize:19)),
    const Text('عبادة • ذكر • علم • طمأنينة'),
   ]))),
   const SizedBox(height:14),
   const PrayerCountdownCard(),
   GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),itemCount:items.length,
    gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,crossAxisSpacing:10,mainAxisSpacing:10,childAspectRatio:1.35),
    itemBuilder:(c,i)=>Card(child:InkWell(onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>items[i].$3)),
     child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(items[i].$2,size:34),const SizedBox(height:8),Text(items[i].$1)])))),
   const Text('التاريخ الهجري حسابي وقد يختلف عن رؤية الهلال المحلية. مواقيت الصلاة والقبلة تتطلب إذن الموقع.',textAlign:TextAlign.center),
  ])));
 }
}
Future<Position> _position()async{
 var p=await Geolocator.checkPermission();if(p==LocationPermission.denied)p=await Geolocator.requestPermission();
 if(p==LocationPermission.denied||p==LocationPermission.deniedForever)throw Exception('يلزم السماح بالموقع.');
 return Geolocator.getCurrentPosition();
}
class PrayerPage extends StatefulWidget{const PrayerPage({super.key});@override State<PrayerPage> createState()=>_PrayerPageState();}
class _PrayerPageState extends State<PrayerPage>{
 Map<String,dynamic>? data;String? error;bool busy=false;String method='4';
 @override void initState(){super.initState();SharedPreferences.getInstance().then((prefs){if(mounted)setState(()=>method=prefs.getString('islamic.prayer.method')??'4');});}
 Future<void> load()async{setState(()=>busy=true);try{
  final p=await _position(),d=DateTime.now();
  final u=Uri.https('api.aladhan.com','/v1/timings/'+d.day.toString()+'-'+d.month.toString()+'-'+d.year.toString(),{'latitude':p.latitude.toString(),'longitude':p.longitude.toString(),'method':method});
  final r=await http.get(u).timeout(const Duration(seconds:20));final j=jsonDecode(r.body);
  if(r.statusCode!=200||j['code']!=200)throw Exception('تعذر جلب المواقيت.');
  final timings=Map<String,dynamic>.from(j['data']['timings']);
  final prefs=await SharedPreferences.getInstance();
  await prefs.setString('islamic.prayer.cache',jsonEncode({'timings':timings,'date':d.toIso8601String().substring(0,10),'method':method,'latitude':p.latitude,'longitude':p.longitude}));
  await prefs.setString('islamic.prayer.method',method);
  await prefs.setString('islamic.prayer.location', '${p.latitude},${p.longitude}');
  if(mounted)setState(()=>{data=timings,error=null});
 }catch(e){
  final cached=(await SharedPreferences.getInstance()).getString('islamic.prayer.cache');
  if(cached!=null){
   final decoded=Map<String,dynamic>.from(jsonDecode(cached));
   final cachedDate=decoded['date'];
   final cachedMethod=decoded['method'];
   final cachedTimings=decoded['timings'] is Map ? decoded['timings'] : decoded;
   final today=DateTime.now().toIso8601String().substring(0,10);
   if(cachedDate==today && (cachedMethod==null || cachedMethod==method)){
    if(mounted)setState(()=>{data=Map<String,dynamic>.from(cachedTimings),error='تعذر الاتصال؛ تعرض مواقيت اليوم المحفوظة.'});
   }else if(mounted){
    setState(()=>{data=null,error='لا توجد مواقيت محفوظة لهذا اليوم وطريقة الحساب؛ اتصل بالإنترنت للتحديث.'});
   }
  }else if(mounted)setState(()=>error=e.toString());
 }finally{if(mounted)setState(()=>busy=false);}}
 @override Widget build(BuildContext c){const names={'Fajr':'الفجر','Sunrise':'الشروق','Dhuhr':'الظهر','Asr':'العصر','Maghrib':'المغرب','Isha':'العشاء'};
 return Scaffold(appBar:AppBar(title:const Text('مواقيت الصلاة')),body:ListView(padding:const EdgeInsets.all(16),children:[
  DropdownButtonFormField(value:method,decoration:const InputDecoration(labelText:'طريقة الحساب'),items:const [
   DropdownMenuItem(value:'4',child:Text('أم القرى')),DropdownMenuItem(value:'3',child:Text('رابطة العالم الإسلامي')),DropdownMenuItem(value:'5',child:Text('المصرية للمساحة')),DropdownMenuItem(value:'2',child:Text('ISNA'))],onChanged:(v)async{setState(()=>method=v??'4');await (await SharedPreferences.getInstance()).setString('islamic.prayer.method',method);}),
  FilledButton(onPressed:busy?null:load,child:Text(busy?'جارٍ التحميل':'تحديد الموقع وحساب المواقيت')),
  if(error!=null)Text(error!),if(data!=null)for(final e in names.entries)Card(child:ListTile(title:Text(e.value),trailing:Text((data![e.key]??'--').toString(),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)))),
  OutlinedButton.icon(onPressed:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const IslamicReminderSettingsScreen())),icon:const Icon(Icons.notifications_active),label:const Text('إعداد الأذان والتنبيهات')),
  const Text('راجع التوقيت الرسمي المحلي عند وجود اختلاف.',textAlign:TextAlign.center),
 ]));}
}
class DhikrPage extends StatefulWidget{const DhikrPage({super.key});@override State<DhikrPage> createState()=>_DhikrPageState();}
class _DhikrPageState extends State<DhikrPage>{
 final entries=< (String,String,int,String)>[
 ('التسبيح','سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',100,'صحيح البخاري وصحيح مسلم'),
 ('الاستغفار','أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',100,'صحيح البخاري'),
 ('دعاء النوم','بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',1,'صحيح البخاري'),
 ('دعاء الكرب','لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',1,'سورة الأنبياء: 87'),
 ('التهليل','لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',100,'صحيح البخاري وصحيح مسلم'),
 ('أذكار الصباح','أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ وَالْحَمْدُ لِلَّهِ',1,'صحيح مسلم، من أذكار الصباح'),
 ('أذكار المساء','أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ وَالْحَمْدُ لِلَّهِ',1,'صحيح مسلم، من أذكار المساء'),
 ('سيد الاستغفار','اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ',1,'صحيح البخاري 6306'),
 ('الإخلاص والمعوذتان','تُقرأ سور الإخلاص والفلق والناس كاملة',3,'سنن أبي داود 5082 والترمذي؛ ثلاث مرات صباحاً ومساءً'),
 ('بعد الصلاة','سُبْحَانَ اللَّهِ',33,'صحيح مسلم؛ مع الحمد لله والله أكبر'),
 ('الاستيقاظ','الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ',1,'صحيح البخاري'),
 ('دعاء الطعام','بِسْمِ اللَّهِ',1,'سنن أبي داود والترمذي؛ حديث صحيح'),
 ('بعد الطعام','الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنِي هَذَا وَرَزَقَنِيهِ مِنْ غَيْرِ حَوْلٍ مِنِّي وَلَا قُوَّةٍ',1,'سنن أبي داود والترمذي؛ حديث حسن'),
 ('دخول المنزل','بِسْمِ اللَّهِ وَلَجْنَا وَبِسْمِ اللَّهِ خَرَجْنَا وَعَلَى اللَّهِ رَبِّنَا تَوَكَّلْنَا',1,'سنن أبي داود'),
 ('الخروج من المنزل','بِسْمِ اللَّهِ تَوَكَّلْتُ عَلَى اللَّهِ وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',1,'سنن أبي داود والترمذي'),
 ('دعاء السفر','سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ',1,'سورة الزخرف: 13'),
 ];
 final counts=<int,int>{};
 String get _dailyKey=>'islamic.dhikr.'+DateTime.now().toIso8601String().substring(0,10);
 @override void initState(){super.initState();SharedPreferences.getInstance().then((p){final saved=p.getStringList(_dailyKey)??[];if(!mounted)return;setState(()=>{for(var i=0;i<saved.length&&i<entries.length;i++)counts[i]=int.tryParse(saved[i])??0});});}
 Future<void> _change(int i,int delta)async{setState(()=>counts[i]=((counts[i]??0)+delta).clamp(0,entries[i].$3));final p=await SharedPreferences.getInstance();await p.setStringList(_dailyKey,List.generate(entries.length,(index)=>(counts[index]??0).toString()));}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('الأذكار والأدعية')),body:ListView(padding:const EdgeInsets.all(14),children:[
  for(var i=0;i<entries.length;i++)Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Text(entries[i].$1,style:const TextStyle(fontWeight:FontWeight.bold)),
   Text(entries[i].$2,textAlign:TextAlign.center,style:const TextStyle(fontSize:21,height:1.9)),
   Text(entries[i].$4,style:Theme.of(c).textTheme.bodySmall),
   Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
    Text((counts[i]??0).toString()+' / '+entries[i].$3.toString()),
    FilledButton.tonal(onPressed:()=>_change(i,1),child:const Text('+1')),
    TextButton(onPressed:()=>_change(i,-(counts[i]??0)),child:const Text('تصفير')),
   ]),
  ]))),
 ]));
}
class TasbihPage extends StatefulWidget{const TasbihPage({super.key});@override State<TasbihPage> createState()=>_TasbihPageState();}
class _TasbihPageState extends State<TasbihPage>{
 int count=0,goal=100;String phrase='سُبْحَانَ اللَّهِ وَبِحَمْدِهِ';
 @override void initState(){super.initState();SharedPreferences.getInstance().then((p){if(mounted)setState(()=>count=p.getInt('islamic.tasbih')??0);});}
 Future<void> save()async{(await SharedPreferences.getInstance()).setInt('islamic.tasbih',count);}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('المسبحة الإلكترونية')),body:Center(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
  DropdownButton<String>(value:phrase,items:const ['سُبْحَانَ اللَّهِ وَبِحَمْدِهِ','أَسْتَغْفِرُ اللَّهَ','الْحَمْدُ لِلَّهِ','اللَّهُ أَكْبَرُ'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>setState(()=>phrase=v??phrase)),
  Text(phrase,textAlign:TextAlign.center,style:const TextStyle(fontSize:22)),Text(count.toString(),style:const TextStyle(fontSize:64,fontWeight:FontWeight.bold)),Text('الهدف: '+goal.toString()),
  SizedBox(width:180,height:180,child:FilledButton(onPressed:(){setState(()=>count++);save();},style:FilledButton.styleFrom(shape:const CircleBorder()),child:const Icon(Icons.touch_app,size:55))),
  Row(mainAxisAlignment:MainAxisAlignment.center,children:[TextButton(onPressed:()=>setState(()=>goal=33),child:const Text('33')),TextButton(onPressed:()=>setState(()=>goal=100),child:const Text('100')),TextButton(onPressed:(){setState(()=>count=0);save();},child:const Text('تصفير'))]),
 ])));
}
class QiblaPage extends StatefulWidget{const QiblaPage({super.key});@override State<QiblaPage> createState()=>_QiblaPageState();}
class _QiblaPageState extends State<QiblaPage>{
 double? bearing,distance;String? error;
 Future<void> locate()async{try{final p=await _position();const lat2=21.4225,lon2=39.8262;final lat=p.latitude*math.pi/180,t=lat2*math.pi/180,dl=(lon2-p.longitude)*math.pi/180;
 final y=math.sin(dl),x=math.cos(lat)*math.tan(t)-math.sin(lat)*math.cos(dl);
 setState(()=>{bearing=(math.atan2(y,x)*180/math.pi+360)%360,distance=Geolocator.distanceBetween(p.latitude,p.longitude,lat2,lon2)/1000,error=null});
 }catch(e){setState(()=>error=e.toString());}}
 Future<void> mosques()async{try{final p=await _position();final q='[out:json];(node["amenity"="place_of_worship"](around:5000,'+p.latitude.toString()+','+p.longitude.toString()+');way["amenity"="place_of_worship"](around:5000,'+p.latitude.toString()+','+p.longitude.toString()+'););out center tags 15;';
 final r=await http.post(Uri.parse('https://overpass-api.de/api/interpreter'),body:{'data':q}).timeout(const Duration(seconds:25));if(r.statusCode!=200)throw Exception('تعذر البحث.');
 final rows=(jsonDecode(r.body)['elements'] as List).where((e)=>((e['tags'] as Map?)?['religion']=='muslim')||((e['tags'] as Map?)?['name']!=null)).take(15);
 if(!mounted)return;showModalBottomSheet(context:context,builder:(c)=>ListView(children:[const ListTile(title:Text('أماكن عبادة قريبة؛ تحقق من كونها مسجداً')),for(final e in rows)ListTile(leading:const Icon(Icons.mosque),title:Text(((e['tags'] as Map?)?['name']??'مكان عبادة').toString()))]));
 }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('القبلة والمساجد')),body:ListView(padding:const EdgeInsets.all(20),children:[
 const Icon(Icons.explore,size:90),const Text('اتجاه القبلة من الشمال الجغرافي',textAlign:TextAlign.center),
 if(bearing!=null)Text(bearing!.toStringAsFixed(1)+'°',textAlign:TextAlign.center,style:const TextStyle(fontSize:42)),
 if(distance!=null)Text('المسافة إلى الكعبة: '+distance!.toStringAsFixed(0)+' كم',textAlign:TextAlign.center),
 FilledButton(onPressed:locate,child:const Text('احسب اتجاه القبلة')),OutlinedButton(onPressed:mosques,child:const Text('المساجد القريبة')),
 if(error!=null)Text(error!),const Text('زاوية القبلة محسوبة من الشمال الجغرافي وليست بوصلة حية.',textAlign:TextAlign.center),
 ]));
}
class HijriPage extends StatelessWidget{const HijriPage({super.key});@override Widget build(BuildContext c){final h=HijriService.fromGregorian(DateTime.now());final m=List.generate(12,(i)=>HijriService.getHijriMonth(i+1));const events=< (int,int,String)>[(1,1,'بداية شهر محرم'),(10,1,'يوم عاشوراء'),(1,9,'بداية رمضان'),(1,10,'عيد الفطر'),(9,12,'يوم عرفة'),(10,12,'عيد الأضحى')];return Scaffold(appBar:AppBar(title:const Text('التقويم الهجري')),body:ListView(children:[
 Padding(padding:const EdgeInsets.all(20),child:Text(h.day.toString()+' '+m[h.month-1]+' '+h.year.toString()+' هـ',textAlign:TextAlign.center,style:const TextStyle(fontSize:25))),
 for(var i=0;i<12;i++)ListTile(title:Text(m[i]),subtitle:Text('الأيام الحسابية: '+HijriService.getMonthLength(i+1,h.year).toString())),
 const ListTile(title:Text('المناسبات الإسلامية'),subtitle:Text('تواريخها تقريبية وتُثبت برؤية الهلال والجهات الرسمية.')),
 for(final e in events)ListTile(leading:const Icon(Icons.event),title:Text(e.$3),subtitle:Text(e.$1.toString()+' '+m[e.$2-1])),
 const Padding(padding:EdgeInsets.all(12),child:Text('المناسبات: رمضان، عيد الفطر، يوم عرفة، عيد الأضحى، عاشوراء. تتغير التواريخ وفق رؤية الهلال.',textAlign:TextAlign.center)),
 ]));}}
class ZakatPage extends StatefulWidget{const ZakatPage({super.key});@override State<ZakatPage> createState()=>_ZakatPageState();}
class _ZakatPageState extends State<ZakatPage>{
 final money=TextEditingController(),gold=TextEditingController(),silver=TextEditingController();double n(TextEditingController c)=>double.tryParse(c.text.replaceAll(',','.'))??0;
 @override void dispose(){money.dispose();gold.dispose();silver.dispose();super.dispose();}
 @override Widget build(BuildContext c){final total=n(money)+n(gold)+n(silver);return Scaffold(appBar:AppBar(title:const Text('حاسبة الزكاة')),body:ListView(padding:const EdgeInsets.all(16),children:[
 const Text('أدخل القيم النقدية المكافئة بعملة واحدة.'),
 for(final e in [(money,'النقد والمدخرات'),(gold,'قيمة الذهب'),(silver,'قيمة الفضة')])Padding(padding:const EdgeInsets.symmetric(vertical:6),child:TextField(controller:e.$1,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:e.$2,border:const OutlineInputBorder()))),
 FilledButton(onPressed:()=>setState((){}),child:const Text('احسب 2.5%')),
 Text('الزكاة التقديرية: '+(total*.025).toStringAsFixed(2),textAlign:TextAlign.center,style:const TextStyle(fontSize:24,fontWeight:FontWeight.bold)),
 const Text('تقدير مبسط يفترض اكتمال النصاب وحولان الحول وانطباق الشروط. لا يحسب الديون أو عروض التجارة أو أحكام الذهب المستعمل. تحقق من النصاب المحلي واسأل جهة علمية موثوقة.',textAlign:TextAlign.center),
 ]));}
}
class WorshipPage extends StatefulWidget{const WorshipPage({super.key});@override State<WorshipPage> createState()=>_WorshipPageState();}
class _WorshipPageState extends State<WorshipPage>{
 final items=['صيام اليوم','ورد القرآن','صدقة اليوم','قيام الليل','صلة الرحم'];final done=<String>{};int qada=0;String get k=>'islamic.worship.'+DateTime.now().toIso8601String().substring(0,10);
 @override void initState(){super.initState();SharedPreferences.getInstance().then((p){if(mounted)setState((){done.addAll(p.getStringList(k)??[]);qada=p.getInt('islamic.qada.fast')??0;});});}
 Future<void> toggle(String s,bool v)async{setState(()=>v?done.add(s):done.remove(s));(await SharedPreferences.getInstance()).setStringList(k,done.toList());}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('متابعة العبادات')),body:ListView(padding:const EdgeInsets.all(16),children:[
 const Text('قائمة اختيارية خاصة بك وليست حكماً على قبول العبادة.',textAlign:TextAlign.center),
 for(final s in items)CheckboxListTile(value:done.contains(s),onChanged:(v)=>toggle(s,v??false),title:Text(s)),
 Text('أُنجز '+done.length.toString()+' من '+items.length.toString(),textAlign:TextAlign.center),
 Card(child:ListTile(title:const Text('أيام الصيام الواجب قضاؤها'),subtitle:Text(qada.toString()+' يوم'),trailing:Row(mainAxisSize:MainAxisSize.min,children:[IconButton(onPressed:qada>0?()async{setState(()=>qada--);(await SharedPreferences.getInstance()).setInt('islamic.qada.fast',qada);}:null,icon:const Icon(Icons.remove)),IconButton(onPressed:()async{setState(()=>qada++);(await SharedPreferences.getInstance()).setInt('islamic.qada.fast',qada);},icon:const Icon(Icons.add))]))),
 ]));
}
class HadithPage extends StatelessWidget{const HadithPage({super.key});
 static const data=[
 ('إنما الأعمال بالنيات','صحيح البخاري 1؛ صحيح مسلم 1907'),('الدين النصيحة','صحيح مسلم 55'),
 ('من كان يؤمن بالله واليوم الآخر فليقل خيراً أو ليصمت','صحيح البخاري 6018؛ صحيح مسلم 47'),
 ('لا يؤمن أحدكم حتى يحب لأخيه ما يحب لنفسه','صحيح البخاري 13؛ صحيح مسلم 45'),
 ('الكلمة الطيبة صدقة','صحيح البخاري 2989؛ صحيح مسلم 1009'),
 ('يسروا ولا تعسروا وبشروا ولا تنفروا','صحيح البخاري 69؛ صحيح مسلم 1734'),
 ('الطهور شطر الإيمان','صحيح مسلم 223'),('من لا يرحم لا يُرحم','صحيح البخاري 5997؛ صحيح مسلم 2318')];
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('الأحاديث النبوية')),body:ListView(padding:const EdgeInsets.all(14),children:[
 const Text('مختارات من الأحاديث الصحيحة'),
 for(final e in data)Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(children:[Text(e.$1,textAlign:TextAlign.center,style:const TextStyle(fontSize:20,height:1.8)),Text(e.$2,style:Theme.of(c).textTheme.bodySmall)]))),
 const Text('مكتبة أولية مختصرة؛ لم تُضف بعد موسوعة الأربعين النووية والسيرة والتخريج الموسع.',textAlign:TextAlign.center),
 ]));
}
