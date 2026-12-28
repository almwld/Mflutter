import 'dart:async';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../../core/astronomy/jpl_horizons_service.dart';

/// Camera-backed sky overlay. It is an orientation aid, not a calibrated
/// scientific instrument; magnetic interference and device alignment matter.
class SkyObserverScreen extends StatefulWidget {
  const SkyObserverScreen({super.key});
  @override
  State<SkyObserverScreen> createState()=>_SkyObserverScreenState();
}
class _SkyObserverScreenState extends State<SkyObserverScreen> with WidgetsBindingObserver {
  CameraController? _camera;
  StreamSubscription<MagnetometerEvent>? _magSub;
  StreamSubscription<AccelerometerEvent>? _accSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;
  DateTime? _gyroAt;
  double _gyroHeading=0;
  bool _gyroInitialized=false;
  Position? _position;
  Map<String,JplObserverPosition> _bodies=<String,JplObserverPosition>{};
  bool _ephemerisLoading=false;
  double _mx=0,_my=0,_mz=0,_ax=0,_ay=0,_az=9.8;
  double _heading=0,_pitch=0;
  bool _cameraLoading=true;
  String? _message;
  static const _stars=<(_Star,String)>[
    (_Star('Sirius',6.7525,-16.7161), 'الشعرى اليمانية'),
    (_Star('Canopus',6.3992,-52.6957), 'سهيل'),
    (_Star('Arcturus',14.2611,19.1825), 'السماك الرامح'),
    (_Star('Vega',18.6156,38.7837), 'النسر الواقع'),
    (_Star('Capella',5.2782,45.998), 'العيوق'),
    (_Star('Rigel',5.2423,-8.2016), 'رجل الجبار'),
    (_Star('Betelgeuse',5.9195,7.4071), 'منكب الجوزاء'),
    (_Star('Altair',19.8464,8.8683), 'النسر الطائر'),
    (_Star('Aldebaran',4.5987,16.5093), 'الدبران'),
    (_Star('Spica',13.4199,-11.1614), 'السماك الأعزل'),
    (_Star('Antares',16.4901,-26.432), 'قلب العقرب'),
    (_Star('Fomalhaut',22.9608,-29.6222), 'فم الحوت'),
  ];
  @override
  void initState(){
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startSensors();
    _loadLocation();
    _initCamera();
  }
  void _startSensors(){
    _magSub=magnetometerEventStream().listen((e){
      _mx=e.x;_my=e.y;_mz=e.z;_updateOrientation();
    },onError:(_)=>_setMessage('تعذر قراءة مستشعر المجال المغناطيسي.'));
    _accSub=accelerometerEventStream().listen((e){
      _ax=e.x;_ay=e.y;_az=e.z;_updateOrientation();
    },onError:(_)=>_setMessage('تعذر قراءة مقياس التسارع.'));
    _gyroSub=gyroscopeEventStream().listen((e){
      final now=DateTime.now();
      if(_gyroAt!=null&&_gyroInitialized){
        // Ignore long scheduling gaps and soften angular velocity so the
        // telescope overlay follows deliberate hand movement instead of
        // jumping after delayed sensor callbacks.
        final elapsed=now.difference(_gyroAt!).inMicroseconds/1000000;
        final dt=elapsed.clamp(0.0,0.1).toDouble();
        const gyroSensitivity=0.45;
        _gyroHeading=(_gyroHeading+e.z*dt*gyroSensitivity*180/math.pi+360)%360;
      }
      _gyroAt=now;
      _updateOrientation();
    },onError:(_)=>_setMessage('تعذر قراءة الجيروسكوب.'));
  }
  void _updateOrientation(){
    final roll=math.atan2(_ay,_az);
    final pitch=math.atan2(-_ax,math.sqrt(_ay*_ay+_az*_az));
    final hx=_mx*math.cos(pitch)+_mz*math.sin(pitch);
    final hy=_mx*math.sin(roll)*math.sin(pitch)+_my*math.cos(roll)-_mz*math.sin(roll)*math.cos(pitch);
    final magnetic=(math.atan2(hy,hx)*180/math.pi+360)%360;
    if(!_gyroInitialized){_gyroHeading=magnetic;_gyroInitialized=true;}
    final correction=(magnetic-_gyroHeading+540)%360-180;
    _gyroHeading=(_gyroHeading+correction*.08+360)%360;
    final h=_gyroHeading;
    final p=pitch*180/math.pi;
    if(!mounted)return;
    if((h-_heading).abs()>0.7||(p-_pitch).abs()>0.7){
      setState(() { _heading=h; _pitch=p; });
    }
  }
  Future<void> _loadLocation() async {
    try{
      if(!await Geolocator.isLocationServiceEnabled())throw Exception('فعّل خدمة الموقع لحساب اتجاه النجوم.');
      var permission=await Geolocator.checkPermission();
      if(permission==LocationPermission.denied)permission=await Geolocator.requestPermission();
      if(permission==LocationPermission.denied||permission==LocationPermission.deniedForever)throw Exception('إذن الموقع غير متاح.');
      final p=await Geolocator.getCurrentPosition(locationSettings:const LocationSettings(accuracy:LocationAccuracy.medium));
      if(mounted){setState(()=>_position=p);_loadBodies(p);}
    }catch(e){_setMessage(e.toString().replaceFirst('Exception: ',''));}
  }
  Future<void> _loadBodies(Position site) async {
    if(mounted)setState(()=>_ephemerisLoading=true);
    try{
      final values=await JplHorizonsService().fetch(
        DateTime.now(),latitude:site.latitude,longitude:site.longitude,
        altitudeMeters:site.altitude,
      );
      if(mounted)setState(()=>_bodies=values);
    }catch(error){
      _setMessage('تعذر تحميل مواقع الكواكب من JPL: '+error.toString());
    }finally{
      if(mounted)setState(()=>_ephemerisLoading=false);
    }
  }
  void _setMessage(String s){if(mounted)setState(()=>_message=s);}
  Future<void> _initCamera() async {
    try{
      final cameras=await availableCameras();
      if(cameras.isEmpty)throw Exception('لا توجد كاميرا متاحة.');
      final selected=cameras.firstWhere((c)=>c.lensDirection==CameraLensDirection.back,orElse:()=>cameras.first);
      final controller=CameraController(selected,ResolutionPreset.medium,enableAudio:false);
      await controller.initialize();
      if(!mounted){await controller.dispose();return;}
      setState(() { _camera=controller; _cameraLoading=false; });
    }catch(e){if(mounted)setState(() { _cameraLoading=false; _message=e.toString(); });}
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if(state==AppLifecycleState.inactive||state==AppLifecycleState.paused){
      final c=_camera;_camera=null;
      if(c!=null)await c.dispose();
    }else if(state==AppLifecycleState.resumed&&_camera==null){
      _initCamera();
    }
  }
  @override
  void dispose(){
    WidgetsBinding.instance.removeObserver(this);
    _magSub?.cancel();_accSub?.cancel();_gyroSub?.cancel();_camera?.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context){
    return Scaffold(
      backgroundColor:const Color(0xFF020711),
      appBar:AppBar(
        backgroundColor:const Color(0xFF071326),foregroundColor:Colors.white,
        title:const Text('مرصد السماء الموجّه'),
        actions:[IconButton(onPressed:_loadLocation,icon:const Icon(Icons.my_location),tooltip:'تحديث الموقع')],
      ),
      body:Stack(fit:StackFit.expand,children:[
        if(_camera!=null&&_camera!.value.isInitialized)
          CameraPreview(_camera!)
        else
          const DecoratedBox(decoration:BoxDecoration(gradient:RadialGradient(colors:[Color(0xFF14264A),Color(0xFF020711)]))),
        if(_position!=null)
          CustomPaint(painter:_ObserverPainter(
            stars:_stars,latitude:_position!.latitude,longitude:_position!.longitude,
            heading:_heading,pitch:_pitch,date:DateTime.now(),bodies:_bodies.values.toList(growable:false),
          )),
        SafeArea(child:Column(children:[
          Padding(padding:const EdgeInsets.all(12),child:Row(children:[
            _readout('الاتجاه',_heading.toStringAsFixed(0)+'°'),
            const SizedBox(width:8),_readout('الميل',_pitch.toStringAsFixed(0)+'°'),
            const SizedBox(width:8),_readout('الموقع',_position==null?'…':'محدد'),
          ])),
          const Spacer(),
          Container(width:double.infinity,padding:const EdgeInsets.all(14),color:Colors.black.withOpacity(.56),
            child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Text(_position==null?'بانتظار تحديد الموقع':'وجّه الهاتف ببطء نحو السماء؛ أسماء النجوم تظهر تقريبياً قرب اتجاهها.',
                textDirection:TextDirection.rtl,style:const TextStyle(color:Colors.white,fontSize:13,height:1.5)),
              if(_cameraLoading||_ephemerisLoading)const LinearProgressIndicator(),
              if(_message!=null)Text(_message!,textDirection:TextDirection.rtl,style:const TextStyle(color:Colors.amber,fontSize:11)),
              const SizedBox(height:5),
              const Text('تنبيه: البوصلة تتأثر بالمغناطيس والمعادن. حرّك الجهاز على شكل رقم 8 للمعايرة. طبقة النجوم تقريبية وليست قياساً بصرياً معتمداً.',
                textDirection:TextDirection.rtl,style:TextStyle(color:Colors.white70,fontSize:10,height:1.5)),
            ])),
        ])),
      ]),
    );
  }
  Widget _readout(String label,String value)=>Expanded(child:Container(
    padding:const EdgeInsets.symmetric(horizontal:8,vertical:9),
    decoration:BoxDecoration(color:Colors.black.withOpacity(.5),borderRadius:BorderRadius.circular(12)),
    child:Column(children:[Text(label,style:const TextStyle(color:Colors.white70,fontSize:10)),Text(value,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold))])));
}
class _Star{const _Star(this.name,this.ra,this.dec);final String name;final double ra,dec;}
class _ObserverPainter extends CustomPainter{
  const _ObserverPainter({required this.stars,required this.latitude,required this.longitude,required this.heading,required this.pitch,required this.date,required this.bodies});
  final List<(_Star,String)> stars;final double latitude,longitude,heading,pitch;final DateTime date;
  final List<JplObserverPosition> bodies;
  double _norm(double d)=>(d%360+360)%360;
  @override void paint(Canvas canvas,Size size){
    final jd=date.toUtc().millisecondsSinceEpoch/86400000+2440587.5;
    final t=(jd-2451545)/36525;
    final gmst=_norm(280.46061837+360.98564736629*(jd-2451545)+.000387933*t*t-t*t*t/38710000);
    for(final item in stars){
      final star=item.$1;
      final lst=_norm(gmst+longitude);
      var hour=lst-star.ra*15;
      if(hour>180)hour-=360;if(hour < -180)hour+=360;
      final lat=latitude*math.pi/180, dec=star.dec*math.pi/180, h=hour*math.pi/180;
      final alt=math.asin(math.sin(lat)*math.sin(dec)+math.cos(lat)*math.cos(dec)*math.cos(h))*180/math.pi;
      final az=(math.atan2(math.sin(h),math.cos(h)*math.sin(lat)-math.tan(dec)*math.cos(lat))*180/math.pi+180+360)%360;
      var delta=(az-heading+540)%360-180;
      if(alt < -5||delta.abs()>42)continue;
      final x=size.width/2+delta/84*size.width;
      final y=size.height*.56-(alt-pitch)*size.height/100;
      if(x<0||x>size.width||y<0||y>size.height)continue;
      final paint=Paint()..color=const Color(0xFFFFE7A3);
      canvas.drawCircle(Offset(x,y),3.2,paint);
      final tp=TextPainter(text:TextSpan(text:item.$2,style:const TextStyle(color:Colors.white,fontSize:11,shadows:[Shadow(color:Colors.black,blurRadius:5)])),textDirection:TextDirection.rtl)..layout(maxWidth:100);
      tp.paint(canvas,Offset(x-tp.width/2,y+7));
    }
    for(final body in bodies){
      if(!body.azimuth.isFinite||!body.elevation.isFinite||body.elevation < -3)continue;
      final delta=(body.azimuth-heading+540)%360-180;
      if(delta.abs()>42)continue;
      final x=size.width/2+delta/84*size.width;
      final y=size.height*.56-(body.elevation-pitch)*size.height/100;
      if(x<0||x>size.width||y<0||y>size.height)continue;
      canvas.drawCircle(Offset(x,y),5,Paint()..color=const Color(0xFF8CC8FF));
      final label=TextPainter(
        text:TextSpan(text:body.name,style:const TextStyle(color:Color(0xFFBFE4FF),fontSize:10,fontWeight:FontWeight.bold,shadows:[Shadow(color:Colors.black,blurRadius:5)])),
        textDirection:TextDirection.rtl,
      )..layout(maxWidth:100);
      label.paint(canvas,Offset(x-label.width/2,y+8));
    }
  }
  @override bool shouldRepaint(covariant _ObserverPainter old)=>old.heading!=heading||old.pitch!=pitch||old.latitude!=latitude||old.longitude!=longitude||old.bodies.length!=bodies.length;
}
