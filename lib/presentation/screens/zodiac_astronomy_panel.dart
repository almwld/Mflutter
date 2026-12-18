import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/astronomy/jpl_horizons_service.dart';
import '../../core/astronomy/iau_constellation_boundary_service.dart';
import 'sky_observer_screen.dart';
import '../../core/astronomy/zodiac_ephemeris.dart';

/// Live-input educational astronomy panel. Position calculations are offline
/// approximations and are deliberately labelled as such.
class ZodiacAstronomyPanel extends StatefulWidget {
  const ZodiacAstronomyPanel({super.key, this.isLuma = false});
  final bool isLuma;
  @override
  State<ZodiacAstronomyPanel> createState()=>_ZodiacAstronomyPanelState();
}
class _ZodiacAstronomyPanelState extends State<ZodiacAstronomyPanel> {
  DateTime _date=DateTime.now();
  bool _sidereal=false, _locating=false, _jplLoading=false;
  int _jplRequest=0;
  Map<String,JplObserverPosition> _jpl=<String,JplObserverPosition>{};
  String? _jplError;
  List<List<Offset>> _boundaries=<List<Offset>>[];
  bool _boundariesLoading=false;
  String? _boundaryError;
  Position? _position;
  String? _locationError;
  int _starIndex=0;
  double _zoom=1,_mapStartScale=1;
  Offset _pan=Offset.zero;
  late Solar _sun;
  late Moon _moon;
  late List<Planet> _planets;
  static const _stars=<_Star>[
    _Star('Aldebaran','الدبران','الثور',4.5987,16.5093,65.3,.86,'اسم عربي معناه التابع؛ عملاق أحمر.'),
    _Star('Elnath','النطح','الثور',5.4382,28.6075,134,1.65,'اسم عربي يرتبط بقرن الثور.'),
    _Star('Castor','رأس التوأم المقدم','الجوزاء',7.5767,31.8883,51.6,1.58,'نظام نجمي متعدد.'),
    _Star('Pollux','رأس التوأم المؤخر','الجوزاء',7.7553,28.0262,33.8,1.14,'عملاق برتقالي معروف.'),
    _Star('Regulus','قلب الأسد','الأسد',10.1395,11.9672,79.3,1.35,'اسمه اللاتيني يعني الملك الصغير.'),
    _Star('Spica','السماك الأعزل','العذراء',13.4199,-11.1614,250,.97,'نظام نجمي ثنائي؛ الاسم يعني السنبلة.'),
    _Star('Arcturus','السماك الرامح','العواء',14.261,19.1824,36.7,-.05,'عملاق برتقالي من ألمع نجوم السماء.'),
    _Star('Antares','قلب العقرب','العقرب',16.4901,-26.432,550,1.06,'عملاق أحمر فائق؛ منافس المريخ.'),
    _Star('Rasalhague','رأس الحواء','الحواء',17.5822,12.56,47.3,2.08,'اسم عربي معناه رأس حامل الحية.'),
    _Star('Nunki','النونكي','القوس',18.9211,-26.2967,228,2.02,'من ألمع نجوم القوس.'),
    _Star('Altair','النسر الطائر','العقاب',19.8464,8.8683,16.7,.77,'اسم عربي معناه النسر الطائر.'),
    _Star('Deneb','ذنب الدجاجة','الدجاجة',20.6905,45.2803,2600,1.25,'نجم فائق السطوع؛ المسافة تقديرية.'),
    _Star('Fomalhaut','فم الحوت','الحوت الجنوبي',22.9608,-29.6222,25.1,1.16,'اسم عربي معناه فم الحوت.'),
    _Star('Markab','منكب الفرس','الفرس الأعظم',23.0793,15.2053,133,2.49,'اسم عربي تقليدي.'),
    _Star('Alpheratz','سرة الفرس','المرأة المسلسلة',.1398,29.0904,97,2.06,'ارتبط تاريخياً بكوكبتي الفرس والمرأة المسلسلة.'),
    _Star('Hamal','حمل','الحمل',2.1195,23.4624,66.5,2.00,'النجم ألفا الحمل؛ اسمه العربي هو اسم الكوكبة.'),
    _Star('Sheratan','الشَرَطان','الحمل',1.9118,20.808,59.6,2.64,'نجم ثنائي بصري/طيفي في الحمل.'),
    _Star('Acubens','الزبانة','السرطان',8.9748,11.857,174,4.25,'نجم من نجوم كوكبة السرطان.'),
    _Star('Tarf','الطرف','السرطان',9.1333,9.997,290,3.52,'ألمع نجوم السرطان تقريباً.'),
    _Star('Denebola','ذنب الأسد','الأسد',11.8177,14.572,36.2,2.14,'اسم عربي معناه ذنب الأسد.'),
    _Star('Vindemiatrix','العَوّاء/السنبلة','العذراء',13.0363,10.959,109,2.83,'نجم أصفر عملاق في العذراء.'),
    _Star('Zubenelgenubi','الزُبانا الجنوبي','الميزان',14.8479,-16.0416,75.8,2.75,'اسم عربي قديم يشير إلى كفة الميزان الجنوبية.'),
    _Star('Zubeneschamali','الزُبانا الشمالي','الميزان',15.2834,-9.383,185,2.61,'اسم عربي قديم يشير إلى كفة الميزان الشمالية.'),
    _Star('Shaula','الشولة','العقرب',17.5601,-37.1038,570,1.62,'نجم أزرق لامع في ذيل العقرب.'),
    _Star('Sabik','السابق','الحواء',17.1729,-15.7249,88,2.43,'من ألمع نجوم كوكبة الحواء.'),
    _Star('Kaus Australis','القوس الجنوبي','القوس',18.4029,-34.3846,143,1.79,'ألمع نجوم القوس؛ اسمه يشير إلى القوس الجنوبي.'),
    _Star('Deneb Algedi','ذنب الجدي','الجدي',21.784,-16.1273,39.7,2.85,'اسم عربي معناه ذنب الجدي.'),
    _Star('Dabih','دَبِيح','الجدي',20.3502,-14.7814,328,3.05,'نظام نجمي متعدد في الجدي.'),
    _Star('Sadalsuud','سعد السعود','الدلو',21.5259,-5.5712,540,2.90,'اسم عربي تقليدي في كوكبة الدلو.'),
    _Star('Sadalmelik','سعد الملك','الدلو',22.0964,-0.3198,520,2.96,'اسم عربي تقليدي يعني حظ الملك.'), 
    _Star('Alrescha','الرِشاء','الحوت',2.0341,2.7638,139,3.82,'يربط خيطَي سمكتي الحوت في الرسم التقليدي.'),
    _Star('Alpherg','الفَرغ','الحوت',1.524,15.345,294,3.62,'نجم عملاق في كوكبة الحوت، ويعرف أيضاً بإيتا الحوت.')
  ];
  Color get fg=>widget.isLuma?const Color(0xFFF2F5FC):Theme.of(context).colorScheme.onSurface;
  Color get muted=>fg.withOpacity(.68);
  Color get panel=>widget.isLuma?const Color(0xFF14243A):Theme.of(context).colorScheme.surface;
  Color get accent=>widget.isLuma?const Color(0xFF91B8FF):Theme.of(context).colorScheme.primary;
  @override
  void initState(){super.initState();_calculate();_restoreSettings();_loadBoundaries();}
  Future<void> _restoreSettings() async {
    try{
      final prefs=await SharedPreferences.getInstance();
      final millis=prefs.getInt('zodiac_astronomy_datetime_ms');
      final sidereal=prefs.getBool('zodiac_astronomy_sidereal');
      if(!mounted)return;
      setState((){
        if(millis!=null)_date=DateTime.fromMillisecondsSinceEpoch(millis);
        if(sidereal!=null)_sidereal=sidereal;
      });
    }catch(_){}
    _calculate();
    _loadJpl();
  }
  Future<void> _saveSettings() async {
    final prefs=await SharedPreferences.getInstance();
    await prefs.setInt('zodiac_astronomy_datetime_ms',_date.millisecondsSinceEpoch);
    await prefs.setBool('zodiac_astronomy_sidereal',_sidereal);
  }
  void _calculate(){
    _sun=ZodiacEphemeris.sun(_date.toUtc());
    _moon=ZodiacEphemeris.moon(_date.toUtc());
    _planets=ZodiacEphemeris.planets(_date.toUtc());
  }
  Future<void> _pickDate() async {
    final d=await showDatePicker(context:context,initialDate:_date,firstDate:DateTime(1900),lastDate:DateTime(2100));
    if(d==null||!mounted)return;
    final tm=await showTimePicker(context:context,initialTime:TimeOfDay.fromDateTime(_date));
    if(tm==null||!mounted)return;
    setState(()=>_date=DateTime(d.year,d.month,d.day,tm.hour,tm.minute));
    _calculate();
    _saveSettings();
    _loadJpl();
  }
  Future<void> _loadBoundaries() async {
    setState(()=>_boundariesLoading=true);
    try{
      final lines=await IauConstellationBoundaryService().load();
      if(mounted)setState((){_boundaries=lines;_boundaryError=null;});
    }catch(error){
      if(mounted)setState(()=>_boundaryError=error.toString().replaceFirst('Exception: ',''));
    }finally{
      if(mounted)setState(()=>_boundariesLoading=false);
    }
  }
  Future<void> _loadJpl() async {
    final request=++_jplRequest;
    setState(()=>_jplLoading=true);
    try{
      final data=await JplHorizonsService().fetch(
        _date,
        latitude:_position?.latitude,
        longitude:_position?.longitude,
        altitudeMeters:_position?.altitude??0,
      );
      if(!mounted||request!=_jplRequest)return;
      setState((){_jpl=data;_jplError=null;});
    }catch(error){
      if(!mounted||request!=_jplRequest)return;
      setState(()=>_jplError=error.toString().replaceFirst('Exception: ',''));
    }finally{
      if(mounted&&request==_jplRequest)setState(()=>_jplLoading=false);
    }
  }
  Future<void> _locate() async {
    setState(()=>_locating=true);
    try{
      if(!await Geolocator.isLocationServiceEnabled())throw Exception('خدمة الموقع متوقفة.');
      var p=await Geolocator.checkPermission();
      if(p==LocationPermission.denied)p=await Geolocator.requestPermission();
      if(p==LocationPermission.denied||p==LocationPermission.deniedForever)throw Exception('لم يُمنح إذن الموقع.');
      final v=await Geolocator.getCurrentPosition(locationSettings:const LocationSettings(accuracy:LocationAccuracy.medium));
      if(mounted){setState(()=>_position=v);_loadJpl();}
    }catch(e){if(mounted)setState(()=>_locationError=e.toString().replaceFirst('Exception: ',''));
    }finally{if(mounted)setState(()=>_locating=false);}
  }
  @override
  Widget build(BuildContext context){
    final sunLongitude=_sunEclipticLongitude;
    final sid=ZodiacEphemeris.norm(sunLongitude-ZodiacEphemeris.ayanamsa(_date));
    final signLong=_sidereal?sid:sunLongitude;
    final sign=ZodiacEphemeris.signs[(signLong/30).floor()%12];
    final phase=ZodiacEphemeris.norm(_moon.longitude-_sun.longitude);
    final calculatedIllumination=(1-math.cos(phase*math.pi/180))/2;
    final jplMoonIllumination=_jpl['القمر']?.illuminatedPercent;
    final illumination=jplMoonIllumination!=null&&jplMoonIllumination.isFinite?jplMoonIllumination/100:calculatedIllumination;
    final jplSun=_jpl['الشمس'],jplMoon=_jpl['القمر'];
    final jplEpoch=_jpl.isEmpty?'':_jpl.values.first.epochUtc.toIso8601String();
    final rs=_position==null?null:ZodiacEphemeris.riseSet(_date,_position!.latitude,_position!.longitude,
      jplSun?.raDegrees??_sun.ra,jplSun?.declination??_sun.dec);
    final moonRs=_position==null?null:ZodiacEphemeris.riseSet(_date,_position!.latitude,_position!.longitude,
      jplMoon?.raDegrees??_moon.ra,jplMoon?.declination??_moon.dec);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      _heading('الحاسبة الفلكية',Icons.calculate_outlined),
      _card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text('وقت الجهاز المحلي',textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:10)),
        Row(children:[
          Expanded(child:Text(_date.toLocal().toString().substring(0,16),style:TextStyle(color:fg,fontWeight:FontWeight.w700))),
          IconButton(onPressed:_pickDate,icon:Icon(Icons.edit_calendar,color:accent)),
        ]),
        SegmentedButton<bool>(
          segments:const [ButtonSegment(value:false,label:Text('استوائي')),ButtonSegment(value:true,label:Text('نجمي'))],
          selected:{_sidereal},onSelectionChanged:(v){setState(()=>_sidereal=v.first);_saveSettings();},showSelectedIcon:false),
        const SizedBox(height:10),
        _metric('البرج الشمسي المحسوب',sign,accent),
        Text('يُحدد الانتقال من موضع الشمس في اللحظة المختارة، لا من جدول تواريخ ثابت؛ لذلك يمكن أن يختلف اليوم عند حدود البرج بحسب السنة والوقت والمنطقة الزمنية.',textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:10,height:1.5)),
        _metric('الطول الكسوفي الاستوائي',sunLongitude.toStringAsFixed(3)+'°'),
        _metric('مصدر موضع الشمس',_jpl.containsKey('الشمس')?'NASA/JPL Horizons':'نموذج محلي تقريبي'),
        _metric('الطول النجمي التقريبي',sid.toStringAsFixed(3)+'°'),
        _metric('المطلع المستقيم للشمس',ZodiacEphemeris.hours(_sun.ra)),
        _metric('الميل السماوي للشمس',_sun.dec.toStringAsFixed(3)+'°'),
        _metric('المسافة من الأرض',_sun.au.toStringAsFixed(6)+' AU'),
        Text(_sidereal
          ?'النظام النجمي يطرح آيانامشا لاهيري التقريبية ('+ZodiacEphemeris.ayanamsa(_date).toStringAsFixed(3)+'°). توجد مدارس نجمية أخرى.'
          :'النظام الاستوائي يبدأ من نقطة الاعتدال الربيعي ويقسم الدائرة إلى 12 قطاعاً متساوياً، 30° لكل قطاع.',
          textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:11,height:1.5)),
        Text('تتغير العلاقة بين الاعتدال والنجوم بسبب المبادرة المحورية للأرض. هذا حساب منخفض الدقة وليس بديلاً عن JPL Horizons أو Swiss Ephemeris.',
          textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:10,height:1.5)),
      ])),
      const SizedBox(height:12),
      _heading('النموذج المداري المحلي التقريبي',Icons.public),
      _card(Column(children:[
        _body('الشمس','☉','RA '+ZodiacEphemeris.hours(_sun.ra)+' • Dec '+_sun.dec.toStringAsFixed(1)+'°',
          'طول كسوفي '+sunLongitude.toStringAsFixed(2)+'° • '+_sun.au.toStringAsFixed(3)+' AU'),
        const Divider(),
        _body('القمر','☾','إضاءة تقريبية '+(illumination*100).round().toString()+'%',
          _phase(phase)+' • RA '+ZodiacEphemeris.hours(_moon.ra)+' • Dec '+_moon.dec.toStringAsFixed(1)+'° • '+_moon.km.round().toString()+' كم'+_riseLabel(moonRs)),
        const Divider(),
        ..._planets.map((p){
          final state=p.elongation<8?'قرب الاقتران':(p.elongation>150?'قرب التقابل':'استطالة '+p.elongation.toStringAsFixed(1)+'°');
          final observed=_jpl[p.name];
          final times=_position==null?null:ZodiacEphemeris.riseSet(_date,_position!.latitude,_position!.longitude,
            observed?.raDegrees??p.ra,observed?.declination??p.dec);
          return _body(p.name,p.symbol,'RA '+ZodiacEphemeris.hours(p.ra)+' • Dec '+p.dec.toStringAsFixed(1)+'°',
            p.au.toStringAsFixed(3)+' AU • '+state+' • '+(p.retrograde?'تراجع ظاهري':'حركة مباشرة')+_riseLabel(times));
        }),
        Text('حُسب التراجع بمقارنة الطول الكسوفي بيوم سابق. الكواكب محسوبة بعناصر مدارية متوسطة؛ النتائج تقريبية ولا تشمل كل الاضطرابات والكميات الظاهرية.',
          textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:10,height:1.5)),
      ])),
      const SizedBox(height:12),
      _heading('الرصد الدقيق من NASA / JPL Horizons',Icons.satellite_alt),
      _card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[
          Expanded(child:Text(_jpl.isEmpty?'بانتظار بيانات المرصد':(_position==null?'إحداثيات مركز الأرض':'إحداثيات من موقعك الجغرافي'),
            style:TextStyle(color:muted,fontSize:11))),
          IconButton(onPressed:_jplLoading?null:_loadJpl,icon:Icon(Icons.refresh,color:accent),tooltip:'تحديث من JPL'),
        ]),
        if(_jplLoading)const LinearProgressIndicator(),
        if(_jplError!=null)Text('تعذر جلب بيانات JPL: '+_jplError!,textDirection:TextDirection.rtl,
          style:const TextStyle(color:Colors.amber,fontSize:11,height:1.5)),
        if(_jpl.isEmpty&&!_jplLoading&&_jplError==null)
          Text('يلزم اتصال بالإنترنت للحصول على المواضع الفلكية المحسوبة من JPL Horizons.',
            textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:11)),
        ..._jpl.values.map((p)=>_jplTile(p)),
        Text('المصدر: NASA/JPL Horizons Observer Ephemeris. الزمن المرجعي UTC: '+jplEpoch+'. عند تفعيل الموقع تصبح الرؤية Topocentric، وإلا تُعرض من مركز الأرض.',
          textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:10,height:1.5)),
      ])),
      const SizedBox(height:12),
      _heading('الشروق والغروب المحلي',Icons.wb_twilight),
      _card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[
          Expanded(child:Text(_position==null?'الموقع غير محدد':_position!.latitude.toStringAsFixed(3)+'°, '+_position!.longitude.toStringAsFixed(3)+'°',
            style:TextStyle(color:muted,fontSize:11))),
          FilledButton.tonalIcon(onPressed:_locating?null:_locate,
            icon:_locating?const SizedBox(width:14,height:14,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.my_location,size:15),
            label:const Text('موقعي')),
        ]),
        if(_locationError!=null)Text(_locationError!,style:TextStyle(color:muted,fontSize:11)),
        if(rs==null)Text('اسمح بالوصول إلى الموقع لحساب شروق الشمس وغروبها. الموقع لا يغادر الجهاز.',
          textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:11,height:1.5))
        else ...[
          _metric('الشروق',rs.$1==null?'لا يوجد':_time(rs.$1!)),
          _metric('الغروب',rs.$2==null?'لا يوجد':_time(rs.$2!)),
          Text('تقريب هندسي لأفق قياسي؛ لا يشمل التضاريس أو الانكسار المحلي. أوقات القمر والكواكب غير محسوبة بعد.',
            textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:10)),
        ],
      ])),
      const SizedBox(height:12),
      _heading('خريطة النجوم التفاعلية',Icons.star_outline),
      _card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text('خريطة نجوم مع حدود الكوكبات الرسمية وفق إحداثيات J2000. اسحب للتنقل، واضغط على نجم لتحديده، واستخدم إصبعين للتكبير. الخطوط حدود مناطق سماوية وليست أشكالاً مرسومة للنجوم.',
          textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:11,height:1.5)),
        const SizedBox(height:8),
        SizedBox(height:250,child:LayoutBuilder(builder:(context,c){
          return GestureDetector(
            onScaleStart:(_){_mapStartScale=_zoom;},
            onScaleUpdate:(d)=>setState((){_zoom=(_mapStartScale*d.scale).clamp(.8,3.2);_pan+=d.focalPointDelta;}),
            onTapDown:(d){
              var best=.06;int? found;
              for(var i=0;i<_stars.length;i++){
                final s=_stars[i];
                final px=Offset(_pan.dx+(s.ra/24*c.maxWidth)*_zoom,_pan.dy+((90-s.dec)/180*c.maxHeight)*_zoom);
                final distance=(px-d.localPosition).distance/c.maxWidth;
                if(distance<best){best=distance;found=i;}
              }
              if(found!=null)setState(()=>_starIndex=found!);
            },
            child:ClipRRect(borderRadius:BorderRadius.circular(12),child:CustomPaint(
              painter:_SkyPainter(_stars,_starIndex,_zoom,_pan,accent,_boundaries),child:const SizedBox.expand())),
          );
        })),
        if(_boundariesLoading)const LinearProgressIndicator(),
        if(_boundaryError!=null)Text('تعذر تحميل الحدود الرسمية: '+_boundaryError!,textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:10)),
        _starInfo(_stars[_starIndex]),
        const SizedBox(height:10),
        SizedBox(width:double.infinity,child:FilledButton.icon(
          onPressed:()=>Navigator.of(context).push(MaterialPageRoute<void>(
            builder:(_)=>const SkyObserverScreen())),
          icon:const Icon(Icons.camera_alt_outlined),
          label:const Text('فتح مرصد السماء بالكاميرا والبوصلة'),
        )),
        const SizedBox(height:8),
        Text('المسافات والقدور الظاهرية مدوّرة؛ بعض أسماء النجوم عربية تاريخية، وقد تختلف transliterations بين المراجع.',
          textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:10)),
      ])),
      const SizedBox(height:12),
      _heading('العلامات التنجيمية والكوكبات',Icons.compare_arrows),
      _card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        SizedBox(height:150,child:CustomPaint(painter:_ZodiacComparisonPainter(accent))),
        Text('العلامات الاثنتا عشرة قطاعات حسابية متساوية. الكوكبات مناطق سماوية غير متساوية المساحة؛ الاتحاد الفلكي الدولي يقسم السماء إلى 88 كوكبة بحدود رسمية.',
          textDirection:TextDirection.rtl,style:TextStyle(color:fg,fontSize:12,height:1.6)),
        _metric('الكوكبة الثالثة عشرة على مسار الشمس','الحواء Ophiuchus',accent),
        Text('الكوكبات التي يمر بها مسار الشمس: الحمل، الثور، الجوزاء، السرطان، الأسد، العذراء، الميزان، العقرب، الحواء، القوس، الجدي، الدلو، الحوت.',textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:11,height:1.55)),
        Text('يمر مسار الشمس الظاهري عبر الحواء بين العقرب والقوس. لا تدخل في الأبراج الاثني عشر التقليدية لأن ذلك النظام يقسم دائرة البروج إلى 12 قطاعاً ثابتاً ومتساوياً، لا لأن الحواء غير موجودة فلكياً.',
          textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:11,height:1.55)),
        _metric('أثر المبادرة المحورية','اختلاف نقطة الاعتدال عن النجوم'),
        Text('يتغير اتجاه محور الأرض ببطء عبر آلاف السنين، فتتحرك نقطة الاعتدال بالنسبة إلى النجوم. لذلك لا تتطابق العلامات الاستوائية مع الكوكبات المرصودة.',
          textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:11,height:1.55)),
      ])),
      const SizedBox(height:12),
      _heading('دليل النجوم الرئيسية',Icons.brightness_7_outlined),
      _card(Column(children:_stars.map(_starInfo).toList())),
    ]);
  }
  double get _sunEclipticLongitude {
    final observed=_jpl['الشمس'];
    if(observed==null||!observed.raDegrees.isFinite||!observed.declination.isFinite)return _sun.longitude;
    final jd=_date.toUtc().millisecondsSinceEpoch/86400000+2440587.5;
    final centuries=(jd-2451545.0)/36525;
    final epsilon=(23.439291-.0130042*centuries)*math.pi/180;
    final ra=observed.raDegrees*math.pi/180;
    final dec=observed.declination*math.pi/180;
    final longitude=math.atan2(math.sin(ra)*math.cos(epsilon)+math.tan(dec)*math.sin(epsilon),math.cos(ra))*180/math.pi;
    return (longitude%360+360)%360;
  }
  String _phase(double p){
    if(p<22.5||p>337.5)return 'محاق';
    if(p<67.5)return 'هلال متزايد';
    if(p<112.5)return 'تربيع أول';
    if(p<157.5)return 'أحدب متزايد';
    if(p<202.5)return 'بدر';
    if(p<247.5)return 'أحدب متناقص';
    if(p<292.5)return 'تربيع أخير';
    return 'هلال متناقص';
  }
  String _time(DateTime d)=>d.hour.toString().padLeft(2,'0')+':'+d.minute.toString().padLeft(2,'0');
  String _riseLabel((DateTime?,DateTime?)? times){
    if(times==null)return '';
    return ' • طلوع '+(times.$1==null?'—':_time(times.$1!))+' / غروب '+(times.$2==null?'—':_time(times.$2!));
  }
  String _num(double n,[int digits=2])=>n.isFinite?n.toStringAsFixed(digits):'—';
  Widget _jplTile(JplObserverPosition p){
    final isPlanet=!['الشمس','القمر'].contains(p.name);
    final aspect=isPlanet?(p.solarElongation<8?'قرب الاقتران':(p.solarElongation>170?'قرب التقابل':'استطالة')):'';
    final aspectText=isPlanet?' • '+aspect+' '+_num(p.solarElongation)+'°':'';
    final motion=isPlanet?(p.retrograde?' • تراجع ظاهري':' • حركة مباشرة'):'';
    return Padding(
    padding:const EdgeInsets.symmetric(vertical:6),
    child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(p.name,textDirection:TextDirection.rtl,style:TextStyle(color:fg,fontWeight:FontWeight.bold,fontSize:12)),
      Text('RA '+ZodiacEphemeris.hours(p.raDegrees)+' • Dec '+_num(p.declination)+'° • Az '+_num(p.azimuth)+'° • Alt '+_num(p.elevation)+'°',
        style:TextStyle(color:muted,fontSize:10)),
      Text('المسافة '+_num(p.rangeAu,5)+' AU'+aspectText+' • طور '+_num(p.phaseAngle)+'°'+motion+' • '+p.constellation,
        textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:10)),
      if(p.magnitude.isFinite||p.illuminatedPercent.isFinite)
        Text('القدر الظاهري '+_num(p.magnitude)+' • الإضاءة '+_num(p.illuminatedPercent)+'%',
          textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:10)),
      const Divider(height:12),
    ]),
  );
  }
  Widget _heading(String s,IconData i)=>Row(children:[Icon(i,color:accent,size:19),const SizedBox(width:8),Expanded(child:Text(s,textDirection:TextDirection.rtl,style:TextStyle(color:fg,fontSize:16,fontWeight:FontWeight.w800)))]);
  Widget _card(Widget child)=>Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(16),border:Border.all(color:accent.withOpacity(.2))),child:child);
  Widget _metric(String a,String b,[Color? c])=>Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[Expanded(child:Text(a,textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:11))),Flexible(child:Text(b,textAlign:TextAlign.end,style:TextStyle(color:c??fg,fontSize:11,fontWeight:FontWeight.w700)))]));
  Widget _body(String n,String symbol,String a,String b)=>Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[SizedBox(width:30,child:Text(symbol,style:TextStyle(color:accent,fontSize:22))),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Text(n,textDirection:TextDirection.rtl,style:TextStyle(color:fg,fontWeight:FontWeight.bold)),Text(a,style:TextStyle(color:muted,fontSize:10)),Text(b,style:TextStyle(color:muted,fontSize:10))]))]));
  Widget _starInfo(_Star s)=>Container(width:double.infinity,margin:const EdgeInsets.symmetric(vertical:3),padding:const EdgeInsets.all(9),decoration:BoxDecoration(color:accent.withOpacity(.07),borderRadius:BorderRadius.circular(10)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(s.ar+' • '+s.name,textDirection:TextDirection.rtl,style:TextStyle(color:fg,fontWeight:FontWeight.bold,fontSize:12)),Text(s.constellation+' • '+s.distance.toStringAsFixed(1)+' سنة ضوئية • قدر ظاهري '+s.mag.toStringAsFixed(2),textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:10)),Text(s.note,textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:10))]));
}
class _Star{
 const _Star(this.name,this.ar,this.constellation,this.ra,this.dec,this.distance,this.mag,this.note);
 final String name,ar,constellation,note;final double ra,dec,distance,mag;
}
class _SkyPainter extends CustomPainter{
 const _SkyPainter(this.stars,this.selected,this.zoom,this.pan,this.accent,this.boundaries);
 final List<_Star> stars;final int selected;final double zoom;final Offset pan;final Color accent;
 final List<List<Offset>> boundaries;
 @override void paint(Canvas canvas,Size size){
  canvas.drawRect(Offset.zero&size,Paint()..color=const Color(0xFF071326));
  canvas.save();canvas.translate(pan.dx,pan.dy);canvas.scale(zoom);
  final grid=Paint()..color=const Color(0xFF54708D).withOpacity(.25)..strokeWidth=.7;
  for(var i=1;i<8;i++)canvas.drawLine(Offset(size.width*i/8,0),Offset(size.width*i/8,size.height),grid);
  for(var i=1;i<5;i++)canvas.drawLine(Offset(0,size.height*i/5),Offset(size.width,size.height*i/5),grid);
  final borderPaint=Paint()..color=const Color(0xFF79A6D7).withOpacity(.34)..strokeWidth=.65..style=PaintingStyle.stroke;
  for(final line in boundaries){
   if(line.length<2)continue;
   final path=Path()..moveTo(line.first.dx*size.width,line.first.dy*size.height);
   for(final point in line.skip(1)){path.lineTo(point.dx*size.width,point.dy*size.height);}
   canvas.drawPath(path,borderPaint);
  }
  final links=Paint()..color=accent.withOpacity(.3)..strokeWidth=1;
  const pairs=<(int,int)>[(0,1),(2,3),(4,19),(7,23),(8,24),(9,25),(15,16),(17,18),(20,5),(21,22),(26,27),(28,29),(30,31)];
  for(final p in pairs){final a=stars[p.$1],b=stars[p.$2];canvas.drawLine(_point(a,size),_point(b,size),links);}
  for(var i=0;i<stars.length;i++){
   final s=stars[i],pt=_point(s,size),r=(3.5-s.mag.clamp(-.5,3)*.6).clamp(1.2,4.5);
   canvas.drawCircle(pt,r+(i==selected?5:1),Paint()..color=(i==selected?accent:Colors.white).withOpacity(.18));
   canvas.drawCircle(pt,r,Paint()..color=i==selected?accent:const Color(0xFFEAF4FF));
  }
  canvas.restore();
 }
 Offset _point(_Star s,Size size)=>Offset(s.ra/24*size.width,(90-s.dec)/180*size.height);
 @override bool shouldRepaint(covariant _SkyPainter old)=>old.selected!=selected||old.zoom!=zoom||old.pan!=pan||old.accent!=accent||old.boundaries.length!=boundaries.length;
}


class _ZodiacComparisonPainter extends CustomPainter {
  const _ZodiacComparisonPainter(this.accent);
  final Color accent;
  @override
  void paint(Canvas canvas,Size size) {
    final left=Offset(size.width*.25,size.height*.43);
    final right=Offset(size.width*.75,size.height*.43);
    final radius=math.min(size.width*.14,size.height*.28);
    final circle=Paint()..color=accent.withOpacity(.10)..style=PaintingStyle.fill;
    final stroke=Paint()..color=accent.withOpacity(.75)..style=PaintingStyle.stroke..strokeWidth=1.1;
    canvas.drawCircle(left,radius,circle);
    canvas.drawCircle(left,radius,stroke);
    for(var i=0;i<12;i++){
      final angle=i*math.pi/6-math.pi/2;
      canvas.drawLine(left,left+Offset(math.cos(angle),math.sin(angle))*radius,stroke);
    }
    final radial=<double>[1,.88,1.12,.93,1.08,.84,1.13,.91,1.17,.86,1.06,.94,1.15];
    final path=Path();
    for(var i=0;i<radial.length;i++){
      final a=i*math.pi*2/radial.length-math.pi/2;
      final p=right+Offset(math.cos(a),math.sin(a))*radius*radial[i];
      if(i==0){path.moveTo(p.dx,p.dy);}else{path.lineTo(p.dx,p.dy);}
      canvas.drawCircle(p,2.1,Paint()..color=i==8?accent:accent.withOpacity(.75));
    }
    path.close();
    canvas.drawPath(path,stroke);
    canvas.drawCircle(right,radius*.48,Paint()..color=accent.withOpacity(.055)..style=PaintingStyle.fill);
    _label(canvas,'12 قطاعاً متساوياً',Offset(size.width*.25,size.height*.86));
    _label(canvas,'كوكبات غير متساوية',Offset(size.width*.75,size.height*.86));
  }
  void _label(Canvas canvas,String value,Offset center){
    final painter=TextPainter(
      text:TextSpan(text:value,style:TextStyle(color:accent,fontSize:10,fontWeight:FontWeight.w700)),
      textDirection:TextDirection.rtl,
    )..layout();
    painter.paint(canvas,Offset(center.dx-painter.width/2,center.dy-painter.height/2));
  }
  @override
  bool shouldRepaint(covariant _ZodiacComparisonPainter old)=>old.accent!=accent;
}
