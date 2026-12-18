import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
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
  bool _sidereal=false, _locating=false;
  Position? _position;
  String? _locationError;
  int _starIndex=0;
  double _zoom=1;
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
  ];
  Color get fg=>widget.isLuma?const Color(0xFFF2F5FC):Theme.of(context).colorScheme.onSurface;
  Color get muted=>fg.withOpacity(.68);
  Color get panel=>widget.isLuma?const Color(0xFF14243A):Theme.of(context).colorScheme.surface;
  Color get accent=>widget.isLuma?const Color(0xFF91B8FF):Theme.of(context).colorScheme.primary;
  @override
  void initState(){super.initState();_calculate();}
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
  }
  Future<void> _locate() async {
    setState(()=>_locating=true);
    try{
      if(!await Geolocator.isLocationServiceEnabled())throw Exception('خدمة الموقع متوقفة.');
      var p=await Geolocator.checkPermission();
      if(p==LocationPermission.denied)p=await Geolocator.requestPermission();
      if(p==LocationPermission.denied||p==LocationPermission.deniedForever)throw Exception('لم يُمنح إذن الموقع.');
      final v=await Geolocator.getCurrentPosition(locationSettings:const LocationSettings(accuracy:LocationAccuracy.medium));
      if(mounted)setState(()=>_position=v);
    }catch(e){if(mounted)setState(()=>_locationError=e.toString().replaceFirst('Exception: ',''));
    }finally{if(mounted)setState(()=>_locating=false);}
  }
  @override
  Widget build(BuildContext context){
    final sid=ZodiacEphemeris.norm(_sun.longitude-ZodiacEphemeris.ayanamsa(_date));
    final signLong=_sidereal?sid:_sun.longitude;
    final sign=ZodiacEphemeris.signs[(signLong/30).floor()%12];
    final phase=ZodiacEphemeris.norm(_moon.longitude-_sun.longitude);
    final illumination=(1-math.cos(phase*math.pi/180))/2;
    final rs=_position==null?null:ZodiacEphemeris.sunrise(_date,_position!.latitude,_position!.longitude,_sun.dec);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      _heading('الحاسبة الفلكية',Icons.calculate_outlined),
      _card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[
          Expanded(child:Text(_date.toLocal().toString().substring(0,16),style:TextStyle(color:fg,fontWeight:FontWeight.w700))),
          IconButton(onPressed:_pickDate,icon:Icon(Icons.edit_calendar,color:accent)),
        ]),
        SegmentedButton<bool>(
          segments:const [ButtonSegment(value:false,label:Text('استوائي')),ButtonSegment(value:true,label:Text('نجمي'))],
          selected:{_sidereal},onSelectionChanged:(v)=>setState(()=>_sidereal=v.first),showSelectedIcon:false),
        const SizedBox(height:10),
        _metric('البرج الشمسي المحسوب',sign,accent),
        _metric('الطول الكسوفي الاستوائي',_sun.longitude.toStringAsFixed(3)+'°'),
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
      _heading('مواضع الشمس والقمر والكواكب',Icons.public),
      _card(Column(children:[
        _body('الشمس','☉','RA '+ZodiacEphemeris.hours(_sun.ra)+' • Dec '+_sun.dec.toStringAsFixed(1)+'°',
          'طول كسوفي '+_sun.longitude.toStringAsFixed(2)+'° • '+_sun.au.toStringAsFixed(3)+' AU'),
        const Divider(),
        _body('القمر','☾','إضاءة تقريبية '+(illumination*100).round().toString()+'%',
          _phase(phase)+' • RA '+ZodiacEphemeris.hours(_moon.ra)+' • Dec '+_moon.dec.toStringAsFixed(1)+'° • '+_moon.km.round().toString()+' كم'),
        const Divider(),
        ..._planets.map((p){
          final state=p.elongation<8?'قرب الاقتران':(p.elongation>150?'قرب التقابل':'استطالة '+p.elongation.toStringAsFixed(1)+'°');
          return _body(p.name,p.symbol,'RA '+ZodiacEphemeris.hours(p.ra)+' • Dec '+p.dec.toStringAsFixed(1)+'°',
            p.au.toStringAsFixed(3)+' AU • '+state+' • '+(p.retrograde?'تراجع ظاهري':'حركة مباشرة'));
        }),
        Text('حُسب التراجع بمقارنة الطول الكسوفي بيوم سابق. الكواكب محسوبة بعناصر مدارية متوسطة؛ النتائج تقريبية ولا تشمل كل الاضطرابات والكميات الظاهرية.',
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
        Text('مخطط إحداثيات سماوية تقريبي للنجوم اللامعة. اسحب للتنقل، واضغط للتحديد، واستخدم إصبعين للتكبير. هذا ليس رسم حدود IAU الرسمية.',
          textDirection:TextDirection.rtl,style:TextStyle(color:muted,fontSize:11,height:1.5)),
        const SizedBox(height:8),
        SizedBox(height:250,child:LayoutBuilder(builder:(context,c){
          return GestureDetector(
            onScaleUpdate:(d)=>setState((){_zoom=(_zoom*d.scale).clamp(.8,3.2);_pan+=d.focalPointDelta;}),
            onTapDown:(d){
              var best=.06;int? found;
              for(var i=0;i<_stars.length;i++){
                final s=_stars[i];
                final pt=Offset(s.ra/24*c.maxWidth,s.dec);
                final px=Offset((_pan.dx+pt.dx*_zoom),_pan.dy+(90-s.dec)/180*c.maxHeight*_zoom);
                final distance=(px-d.localPosition).distance/c.maxWidth;
                if(distance<best){best=distance;found=i;}
              }
              if(found!=null)setState(()=>_starIndex=found!);
            },
            child:ClipRRect(borderRadius:BorderRadius.circular(12),child:CustomPaint(
              painter:_SkyPainter(_stars,_starIndex,_zoom,_pan,accent),child:const SizedBox.expand())),
          );
        })),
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
        Text('العلامات الاثنتا عشرة قطاعات حسابية متساوية. الكوكبات مناطق سماوية غير متساوية المساحة؛ الاتحاد الفلكي الدولي يقسم السماء إلى 88 كوكبة بحدود رسمية.',
          textDirection:TextDirection.rtl,style:TextStyle(color:fg,fontSize:12,height:1.6)),
        _metric('الكوكبة الثالثة عشرة على مسار الشمس','الحواء Ophiuchus',accent),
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
 const _SkyPainter(this.stars,this.selected,this.zoom,this.pan,this.accent);
 final List<_Star> stars;final int selected;final double zoom;final Offset pan;final Color accent;
 @override void paint(Canvas canvas,Size size){
  canvas.drawRect(Offset.zero&size,Paint()..color=const Color(0xFF071326));
  canvas.save();canvas.translate(pan.dx,pan.dy);canvas.scale(zoom);
  final grid=Paint()..color=const Color(0xFF54708D).withOpacity(.25)..strokeWidth=.7;
  for(var i=1;i<8;i++)canvas.drawLine(Offset(size.width*i/8,0),Offset(size.width*i/8,size.height),grid);
  for(var i=1;i<5;i++)canvas.drawLine(Offset(0,size.height*i/5),Offset(size.width,size.height*i/5),grid);
  final links=Paint()..color=accent.withOpacity(.3)..strokeWidth=1;
  const pairs=< (int,int)>[(0,1),(2,3),(4,5),(7,8),(9,10),(11,12),(13,14)];
  for(final p in pairs){final a=stars[p.$1],b=stars[p.$2];canvas.drawLine(_point(a,size),_point(b,size),links);}
  for(var i=0;i<stars.length;i++){
   final s=stars[i],pt=_point(s,size),r=(3.5-s.mag.clamp(-.5,3)*.6).clamp(1.2,4.5);
   canvas.drawCircle(pt,r+(i==selected?5:1),Paint()..color=(i==selected?accent:Colors.white).withOpacity(.18));
   canvas.drawCircle(pt,r,Paint()..color=i==selected?accent:const Color(0xFFEAF4FF));
  }
  canvas.restore();
 }
 Offset _point(_Star s,Size size)=>Offset(s.ra/24*size.width,(90-s.dec)/180*size.height);
 @override bool shouldRepaint(covariant _SkyPainter old)=>old.selected!=selected||old.zoom!=zoom||old.pan!=pan||old.accent!=accent;
}
