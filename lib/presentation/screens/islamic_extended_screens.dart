import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

Future<Position> islamicPosition() async {
  var p = await Geolocator.checkPermission();
  if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
  if (p == LocationPermission.denied || p == LocationPermission.deniedForever) throw Exception('يلزم السماح بالموقع.');
  return Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 20)));
}
String prayerClock(Object? value) => (value ?? '--').toString().split(' ').first.trim();

class IslamicPrayerNotificationService {
  IslamicPrayerNotificationService._();
  static final instance = IslamicPrayerNotificationService._();
  final plugin = FlutterLocalNotificationsPlugin();
  bool ready = false;
  Future<void> initialize() async {
    if (ready) return;
    tzdata.initializeTimeZones();
    try { final zone = await FlutterTimezone.getLocalTimezone(); tz.setLocalLocation(tz.getLocation(zone)); }
    catch (_) { tz.setLocalLocation(tz.getLocation('Asia/Aden')); }
    await plugin.initialize(
      const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      onDidReceiveNotificationResponse: (response) {
        const prayerPayloads = {'Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'};
        if (prayerPayloads.contains(response.payload)) _playSavedAdhan();
      },
    );
    await plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    final launch = await plugin.getNotificationAppLaunchDetails();
    const prayerPayloads = {'Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'};
    final launchPayload = launch?.notificationResponse?.payload;
    if (launch?.didNotificationLaunchApp == true &&
        prayerPayloads.contains(launchPayload)) {
      await _playSavedAdhan();
    }
    ready = true;
  }
  Future<void> _playSavedAdhan() async {
    final path = (await SharedPreferences.getInstance()).getString('islamic.adhan.path');
    if (path == null || path.isEmpty) return;
    final player = AudioPlayer();
    await player.play(DeviceFileSource(path));
    player.onPlayerComplete.listen((_) => player.dispose());
  }
  Future<int> scheduleMonth(double lat, double lon, String method, bool enabled) async {
    await initialize();
    if (!enabled) {
      await plugin.cancelAll();
      return 0;
    }

    final now = DateTime.now();
    final months = <DateTime>[
      DateTime(now.year, now.month, 1),
      DateTime(now.year, now.month + 1, 1),
    ];
    final calendarDays = <Map<String, dynamic>>[];

    // Fetch the complete rolling window before replacing the active schedule.
    // A temporary network failure therefore does not erase working reminders.
    for (final month in months) {
      final uri = Uri.https(
        'api.aladhan.com',
        '/v1/calendar/${month.year}/${month.month}',
        {
          'latitude': lat.toString(),
          'longitude': lon.toString(),
          'method': method,
        },
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 25));
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200 || body['code'] != 200) {
        throw Exception('تعذر تحميل تقويم الصلاة للشهر ${month.month}.');
      }
      calendarDays.addAll(
        (body['data'] as List).cast<Map<String, dynamic>>(),
      );
    }

    await plugin.cancelAll();
    const prayers = <String, String>{
      'Fajr': 'الفجر',
      'Dhuhr': 'الظهر',
      'Asr': 'العصر',
      'Maghrib': 'المغرب',
      'Isha': 'العشاء',
    };
    var count = 0;

    for (final day in calendarDays) {
      final dateText = day['date']['gregorian']['date'] as String;
      final dateParts = dateText.split('-').reversed.map(int.parse).toList();
      final date = DateTime(dateParts[0], dateParts[1], dateParts[2]);
      final times = day['timings'] as Map<String, dynamic>;

      for (final entry in prayers.entries) {
        final parts = prayerClock(times[entry.key]).split(':');
        if (parts.length < 2) continue;
        final hour = int.tryParse(parts[0]);
        final minute = int.tryParse(parts[1]);
        if (hour == null || minute == null) continue;
        final scheduledAt = tz.TZDateTime(
          tz.local, date.year, date.month, date.day, hour, minute,
        );
        if (!scheduledAt.isAfter(tz.TZDateTime.now(tz.local))) continue;

        final prayerIndex = prayers.keys.toList().indexOf(entry.key);
        final id = date.year * 1000000 +
            date.month * 10000 + date.day * 100 + prayerIndex;
        await plugin.zonedSchedule(
          id,
          'حان وقت صلاة ${entry.value}',
          'حيّ على الصلاة. اضغط لتشغيل ملف الأذان.',
          scheduledAt,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'islamic_prayers', 'مواقيت الصلاة',
              channelDescription: 'تنبيهات الصلوات الخمس وأذكار الصباح والمساء',
              importance: Importance.max,
              priority: Priority.high,
              category: AndroidNotificationCategory.alarm,
            ),
          ),
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: entry.key,
        );
        count++;
      }
    }

    final current = tz.TZDateTime.now(tz.local);
    const dailyReminders = <(int, String, String, int)>[
      (910001, 'أذكار الصباح', 'حان وقت أذكار الصباح.', 7),
      (910002, 'أذكار المساء', 'حان وقت أذكار المساء.', 17),
    ];
    for (final reminder in dailyReminders) {
      var scheduledAt = tz.TZDateTime(
        tz.local, current.year, current.month, current.day, reminder.$4,
      );
      if (!scheduledAt.isAfter(current)) {
        scheduledAt = scheduledAt.add(const Duration(days: 1));
      }
      await plugin.zonedSchedule(
        reminder.$1, reminder.$2, reminder.$3, scheduledAt,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'islamic_adhkar', 'تذكير الأذكار',
            channelDescription: 'تذكير يومي بأذكار الصباح والمساء',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      count++;
    }
    return count;
  }
  Future<void> cancel() async { await initialize(); await plugin.cancelAll(); }
}

class LiveQiblaCompassScreen extends StatefulWidget {
  const LiveQiblaCompassScreen({super.key});
  @override State<LiveQiblaCompassScreen> createState()=>_LiveQiblaCompassScreenState();
}
class _LiveQiblaCompassScreenState extends State<LiveQiblaCompassScreen> {
  StreamSubscription<CompassEvent>? sub; double? heading,bearing,distance; String? error;
  @override void initState(){super.initState();sub=FlutterCompass.events?.listen((e){if(mounted)setState(()=>heading=e.heading);},onError:(_){if(mounted)setState(()=>error='مستشعر البوصلة غير متاح.');});locate();}
  Future<void> locate() async {try{final p=await islamicPosition();const klat=21.422487,klon=39.826206;final a=p.latitude*math.pi/180,b=klat*math.pi/180,d=(klon-p.longitude)*math.pi/180;final y=math.sin(d),x=math.cos(a)*math.tan(b)-math.sin(a)*math.cos(d);if(mounted)setState(()=>{bearing=(math.atan2(y,x)*180/math.pi+360)%360,distance=Geolocator.distanceBetween(p.latitude,p.longitude,klat,klon)/1000,error=null});}catch(e){if(mounted)setState(()=>error=e.toString());}}
  @override void dispose(){sub?.cancel();super.dispose();}
  @override Widget build(BuildContext c){final angle=bearing==null||heading==null?0.0:(bearing!-heading!)*math.pi/180;return Scaffold(appBar:AppBar(title:const Text('بوصلة القبلة الحية')),body:ListView(padding:const EdgeInsets.all(20),children:[const Text('وجّه أعلى الهاتف نحو السهم وأبعده عن المعادن والمغناطيس.',textAlign:TextAlign.center),const SizedBox(height:24),Center(child:SizedBox(width:250,height:250,child:Stack(alignment:Alignment.center,children:[Container(width:240,height:240,decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(width:3,color:Theme.of(c).colorScheme.primary))),const Positioned(top:8,child:Text('N')),const Positioned(bottom:8,child:Text('S')),const Positioned(left:10,child:Text('W')),const Positioned(right:10,child:Text('E')),if(heading!=null&&bearing!=null)Transform.rotate(angle:angle,child:Icon(Icons.navigation,size:145,color:Theme.of(c).colorScheme.primary))else const Icon(Icons.explore,size:100)]))),Text(bearing==null?'تعذر حساب الاتجاه':bearing!.toStringAsFixed(1)+'° من الشمال',textAlign:TextAlign.center,style:Theme.of(c).textTheme.headlineSmall),if(distance!=null)Text('المسافة إلى الكعبة '+distance!.toStringAsFixed(1)+' كم',textAlign:TextAlign.center),if(heading==null)const Text('البوصلة الحية غير متاحة؛ اتجاه القبلة الحسابي محفوظ.',textAlign:TextAlign.center),if(error!=null)Text(error!),FilledButton(onPressed:locate,child:const Text('تحديث الموقع'))]));}
}

class RamadanTimetableScreen extends StatefulWidget {
 const RamadanTimetableScreen({super.key});
 @override State<RamadanTimetableScreen> createState()=>_RamadanTimetableScreenState();
}
class _RamadanTimetableScreenState extends State<RamadanTimetableScreen> {
  int month = DateTime.now().month, year = DateTime.now().year;
  bool busy = false;
  String method = '4';
  String? error;
  List<Map<String, dynamic>> days = [];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) {
        setState(() => method = prefs.getString('islamic.prayer.method') ?? '4');
      }
    });
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final position = await islamicPosition();
      final uri = Uri.https(
        'api.aladhan.com',
        '/v1/calendar/$year/$month',
        {
          'latitude': position.latitude.toString(),
          'longitude': position.longitude.toString(),
          'method': method,
        },
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 25));
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200 || body['code'] != 200) {
        throw Exception('تعذر تحميل الإمساكية.');
      }
      if (mounted) {
        setState(() => days = (body['data'] as List).cast<Map<String, dynamic>>());
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('إمساكية رمضان')),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            const Text(
              'اختر الشهر الميلادي الذي يوافق رمضان في بلدك. الفجر للسحور والمغرب للإفطار.',
              textAlign: TextAlign.center,
            ),
            DropdownButtonFormField<String>(
              value: method,
              decoration: const InputDecoration(labelText: 'طريقة حساب المواقيت'),
              items: const [
                DropdownMenuItem(value: '4', child: Text('أم القرى')),
                DropdownMenuItem(value: '3', child: Text('رابطة العالم الإسلامي')),
                DropdownMenuItem(value: '5', child: Text('الهيئة المصرية')),
                DropdownMenuItem(value: '2', child: Text('ISNA')),
              ],
              onChanged: (value) async { setState(() => method = value ?? method); await (await SharedPreferences.getInstance()).setString('islamic.prayer.method', method); },
            ),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: month,
                    decoration: const InputDecoration(labelText: 'الشهر الميلادي'),
                    items: List.generate(
                      12,
                      (index) => DropdownMenuItem(
                        value: index + 1,
                        child: Text((index + 1).toString()),
                      ),
                    ),
                    onChanged: (value) => setState(() => month = value ?? month),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    key: ValueKey(year),
                    initialValue: year.toString(),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'السنة'),
                    onChanged: (value) => year = int.tryParse(value) ?? year,
                  ),
                ),
              ],
            ),
            FilledButton(
              onPressed: busy ? null : load,
              child: Text(busy ? 'جارٍ التحميل' : 'تحميل الإمساكية'),
            ),
            if (error != null) Text(error!),
            for (final day in days)
              Card(
                child: ListTile(
                  title: Text(day['date']['readable'].toString()),
                  subtitle: Text('الفجر ${prayerClock(day['timings']['Fajr'])}'),
                  trailing: Text('المغرب ${prayerClock(day['timings']['Maghrib'])}'),
                ),
              ),
            const Text(
              'هذه إمساكية حسابية إرشادية؛ راجع إعلان دخول رمضان والتوقيت المعتمد في بلدك.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
}

class IslamicLibraryScreen extends StatelessWidget {
 const IslamicLibraryScreen({super.key});
 static const hadith=< (String,String,String)>[
 ('إنما الأعمال بالنيات','صحيح البخاري 1؛ صحيح مسلم 1907','النية والإخلاص'),('الدين النصيحة','صحيح مسلم 55','النصيحة'),('من كان يؤمن بالله واليوم الآخر فليقل خيراً أو ليصمت','صحيح البخاري 6018؛ صحيح مسلم 47','حفظ اللسان'),('لا يؤمن أحدكم حتى يحب لأخيه ما يحب لنفسه','صحيح البخاري 13؛ صحيح مسلم 45','الأخوة'),('الكلمة الطيبة صدقة','صحيح البخاري 2989؛ صحيح مسلم 1009','الصدقة'),('يسروا ولا تعسروا وبشروا ولا تنفروا','صحيح البخاري 69؛ صحيح مسلم 1734','الرفق'),('الطهور شطر الإيمان','صحيح مسلم 223','الطهارة'),('من لا يرحم لا يُرحم','صحيح البخاري 5997؛ صحيح مسلم 2318','الرحمة'),('أحب الأعمال إلى الله أدومها وإن قل','صحيح البخاري 6464؛ صحيح مسلم 783','المداومة'),('من سلك طريقاً يلتمس فيه علماً سهل الله له به طريقاً إلى الجنة','صحيح مسلم 2699','طلب العلم')];
 static const seerah=< (String,String)>[('المولد والنشأة','وُلد النبي محمد ﷺ في مكة في عام الفيل، ونشأ يتيماً.'),('الشباب والأمانة','عُرف بين قومه بالصادق الأمين وعمل في التجارة.'),('نزول الوحي','نزل الوحي عليه في غار حراء وبدأت الرسالة.'),('الدعوة في مكة','دعا إلى توحيد الله وصبر المسلمون الأوائل على الأذى.'),('الهجرة','هاجر النبي ﷺ إلى المدينة وأُسس مجتمع المسلمين فيها.'),('بناء المجتمع','آخى بين المهاجرين والأنصار ونظم شؤون المدينة.'),('صلح الحديبية','كان الصلح محطة مهمة في انتشار الدعوة.'),('فتح مكة','دخل النبي ﷺ مكة وأعلن العفو والرحمة.'),('حجة الوداع','أدى النبي ﷺ حجة الوداع وأوصى بحقوق الناس.'),('الوفاة','توفي النبي ﷺ في المدينة سنة 11 هـ.')];
 @override Widget build(BuildContext c)=>DefaultTabController(length:2,child:Scaffold(appBar:AppBar(title:const Text('المكتبة الإسلامية'),bottom:const TabBar(tabs:[Tab(text:'الأحاديث'),Tab(text:'السيرة النبوية')])),body:TabBarView(children:[ListView(padding:const EdgeInsets.all(12),children:[const Text('مختارات أولية مع عزو المصادر؛ راجع أرقام الأحاديث في الطبعات المعتمدة عند النقل العلمي.',textAlign:TextAlign.center),for(final h in hadith)Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(children:[Text(h.$1,textAlign:TextAlign.center,style:const TextStyle(fontSize:20,height:1.8)),Text(h.$3),Text(h.$2,style:Theme.of(c).textTheme.bodySmall)])))]),ListView.builder(padding:const EdgeInsets.all(12),itemCount:seerah.length,itemBuilder:(c,i)=>Card(child:ListTile(leading:CircleAvatar(child:Text((i+1).toString())),title:Text(seerah[i].$1),subtitle:Text(seerah[i].$2))))])));
}

class IslamicReminderSettingsScreen extends StatefulWidget {
 const IslamicReminderSettingsScreen({super.key});
 @override State<IslamicReminderSettingsScreen> createState()=>_IslamicReminderSettingsScreenState();
}
class _IslamicReminderSettingsScreenState extends State<IslamicReminderSettingsScreen>{
 bool enabled=false,busy=false;String method='4';String? message,adhanPath;final player=AudioPlayer();
 @override void initState(){super.initState();SharedPreferences.getInstance().then((p){final wasEnabled=p.getBool('islamic.prayer.reminders')??false;if(mounted)setState(()=>{enabled=wasEnabled,method=p.getString('islamic.prayer.method')??'4',adhanPath=p.getString('islamic.adhan.path')});if(wasEnabled&&mounted)schedule(true);});}
 Future<void> pick()async{final f=await FilePicker.platform.pickFiles(type:FileType.audio);final source=f?.files.single.path;if(source==null)return;final dir=await getApplicationSupportDirectory();final ext=source.contains('.')?source.split('.').last:'mp3';final target=File(dir.path+'/selected_adhan.'+ext);await File(source).copy(target.path);await (await SharedPreferences.getInstance()).setString('islamic.adhan.path',target.path);if(mounted)setState(()=>adhanPath=target.path);}
 Future<void> schedule(bool value) async {
  if(!mounted)return;
  setState(()=>{busy=true,message=null});
  try {
   final prefs=await SharedPreferences.getInstance();
   await prefs.setBool('islamic.prayer.reminders',value);
   await prefs.setString('islamic.prayer.method',method);
   if(!value){
    await IslamicPrayerNotificationService.instance.cancel();
    if(mounted)setState(()=>message='تم إيقاف التنبيهات.');
   }else{
    final p=await islamicPosition();
    final n=await IslamicPrayerNotificationService.instance.scheduleMonth(p.latitude,p.longitude,method,true);
    if(mounted)setState(()=>message='تمت جدولة '+n.toString()+' تنبيهاً للشهر الحالي والشهر التالي. تُحدّث تلقائياً عند فتح هذه الشاشة مع اتصال الإنترنت.');
   }
  }catch(e){
   if(mounted)setState(()=>message=e.toString());
  }finally{
   if(mounted)setState(()=>busy=false);
  }
 }
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('الأذان والتنبيهات')),body:ListView(padding:const EdgeInsets.all(16),children:[SwitchListTile(value:enabled,title:const Text('تنبيهات الصلوات الخمس'),subtitle:const Text('تنبيهات محلية مجدولة بحسب موقعك'),onChanged:busy?null:(v){setState(()=>enabled=v);schedule(v);}),DropdownButtonFormField(value:method,decoration:const InputDecoration(labelText:'طريقة الحساب'),items:const [DropdownMenuItem(value:'4',child:Text('أم القرى')),DropdownMenuItem(value:'3',child:Text('رابطة العالم الإسلامي')),DropdownMenuItem(value:'5',child:Text('الهيئة المصرية')),DropdownMenuItem(value:'2',child:Text('ISNA'))],onChanged:(v)=>setState(()=>method=v??method)),OutlinedButton.icon(onPressed:pick,icon:const Icon(Icons.audio_file),label:Text(adhanPath==null?'اختيار ملف أذان من الجهاز':'تغيير ملف الأذان')),if(adhanPath!=null)Text(adhanPath!.split('/').last,maxLines:1,overflow:TextOverflow.ellipsis),FilledButton.icon(onPressed:adhanPath==null?null:()async{try{await player.stop();await player.play(DeviceFileSource(adhanPath!));}catch(e){setState(()=>message='تعذر تشغيل الملف: '+e.toString());}},icon:const Icon(Icons.play_arrow),label:const Text('تشغيل الأذان')),OutlinedButton(onPressed:busy?null:()=>schedule(enabled),child:Text(busy?'جارٍ إعداد التنبيهات':'تحديث جدول التنبيهات')),if(message!=null)Text(message!,textAlign:TextAlign.center),const Text('تستخدم التنبيهات صوت النظام. ملف الأذان المختار يُشغّل عند فتح التنبيه أو تشغيله هنا؛ لا يتم تشغيل ملف مخصص تلقائياً والتطبيق مغلق.',textAlign:TextAlign.center)]));
}
