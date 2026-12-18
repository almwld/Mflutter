import 'dart:math' as math;

/// Educational low-precision ephemeris; not a substitute for JPL Horizons.
class ZodiacEphemeris {
  static const signs = ['الحمل','الثور','الجوزاء','السرطان','الأسد','العذراء','الميزان','العقرب','القوس','الجدي','الدلو','الحوت'];
  static double norm(double x)=>(x%360+360)%360;
  static double rad(double x)=>x*math.pi/180;
  static double deg(double x)=>x*180/math.pi;
  static double sin(double x)=>math.sin(rad(x));
  static double cos(double x)=>math.cos(rad(x));
  static double jd(DateTime t)=>t.toUtc().millisecondsSinceEpoch/86400000+2440587.5;
  static double ayanamsa(DateTime t)=>
    23.85675+(jd(t)-2451545.0)/365.25*50.290966/3600;

  static Solar sun(DateTime t) {
    final c=(jd(t)-2451545)/36525;
    final l0=norm(280.46646+c*(36000.76983+.0003032*c));
    final m=norm(357.52911+c*(35999.05029-.0001537*c));
    final e=.016708634-c*(.000042037+.0000001267*c);
    final eq=sin(m)*(1.914602-c*(.004817+.000014*c))+
      sin(2*m)*(.019993-.000101*c)+sin(3*m)*.000289;
    final omega=125.04-1934.136*c, lon=norm(l0+eq-.00569-.00478*sin(omega));
    final eps=23.439291-.0130042*c+.00256*cos(omega);
    final ra=norm(deg(math.atan2(sin(lon)*cos(eps),cos(lon))));
    final dec=deg(math.asin(sin(eps)*sin(lon)));
    final y=math.pow(math.tan(rad(eps/2)),2).toDouble();
    final et=4*deg(y*math.sin(2*rad(l0))-2*e*math.sin(rad(m))+
      4*e*y*math.sin(rad(m))*math.cos(2*rad(l0))-
      .5*y*y*math.sin(4*rad(l0))-1.25*e*e*math.sin(2*rad(m)));
    final au=1.000001018*(1-e*e)/(1+e*cos(m+eq));
    return Solar(lon,ra,dec,au,et);
  }

  static Moon moon(DateTime t) {
    final d=jd(t)-2451545, l=norm(218.316+13.176396*d);
    final mp=norm(134.963+13.064993*d), ms=norm(357.529+.98560028*d);
    final elong=norm(297.850+12.190749*d), f=norm(93.272+13.229350*d);
    final lon=norm(l+6.289*sin(mp)+1.274*sin(2*elong-mp)+.658*sin(2*elong)+
      .214*sin(2*mp)-.186*sin(ms)-.114*sin(2*f));
    final lat=5.128*sin(f)+.280*sin(mp+f)+.277*sin(mp-f)+.173*sin(2*elong-f);
    const eps=23.4393;
    final x=cos(lon)*cos(lat);
    final y=sin(lon)*cos(lat)*cos(eps)-sin(lat)*sin(eps);
    final z=sin(lon)*cos(lat)*sin(eps)+sin(lat)*cos(eps);
    final ra=norm(deg(math.atan2(y,x))), dec=deg(math.asin(z));
    final km=385001-20905*cos(mp)-3699*cos(2*elong-mp)-2956*cos(2*elong);
    return Moon(lon,ra,dec,km);
  }

  static const _orbits=<Orbit>[
    Orbit('عطارد','☿',.38709927,.20563593,7.00497902,252.25032350,77.45779628,48.33076593,.00000037,.00001906,-.00594749,149472.67411175,.16047689,-.12534081),
    Orbit('الزهرة','♀',.72333566,.00677672,3.39467605,181.97909950,131.60246718,76.67984255,.00000390,-.00004107,-.00078890,58517.81538729,.00268329,-.27769418),
    Orbit('المريخ','♂',1.52371034,.09339410,1.84969142,-4.55343205,-23.94362959,49.55953891,.00001847,.00007882,-.00813131,19140.30268499,.44441088,-.29257343),
    Orbit('المشتري','♃',5.202887,.04838624,1.30439695,34.39644051,14.72847983,100.47390909,-.00011607,-.00013253,-.00183714,3034.74612775,.21252668,.20469106),
    Orbit('زحل','♄',9.53667594,.05386179,2.48599187,49.95424423,92.59887831,113.66242448,-.00125060,-.00050991,.00193609,1222.49362201,-.41897216,-.28867794),
    Orbit('أورانوس','♅',19.18916464,.04725744,.77263783,313.23810451,170.95427630,74.01692503,-.00196176,-.00004397,-.00242939,428.48202785,.40805281,.04240589),
    Orbit('نبتون','♆',30.06992276,.00859048,1.77004347,-55.12002969,44.96476227,131.78422574,.00026291,.00005105,.00035372,218.45945325,-.32241464,-.00508664),
  ];
  static const _earth=Orbit('الأرض','⊕',1.00000261,.01671123,-.00001531,100.46457166,102.93768193,0,.00000562,-.00004392,-.01294668,35999.37244981,.32327364,0);

  static (double,double,double,double) _helio(DateTime t,Orbit o) {
    final c=(jd(t)-2451545)/36525, a=o.a+o.da*c, e=o.e+o.de*c;
    final inc=o.i+o.di*c, peri=o.peri+o.dperi*c, node=o.node+o.dnode*c;
    final mean=norm(o.l+o.dl*c-peri);
    var ecc=mean+e*deg(math.sin(rad(mean)))*(1+e*cos(mean));
    for(var i=0;i<5;i++) { ecc-=(ecc-e*deg(math.sin(rad(ecc)))-mean)/(1-e*cos(ecc)); }
    final xv=a*(cos(ecc)-e), yv=a*math.sqrt(1-e*e)*sin(ecc);
    final v=deg(math.atan2(yv,xv)), r=math.sqrt(xv*xv+yv*yv), arg=v+peri-node;
    final x=r*(cos(node)*cos(arg)-sin(node)*sin(arg)*cos(inc));
    final y=r*(sin(node)*cos(arg)+cos(node)*sin(arg)*cos(inc));
    final z=r*sin(arg)*sin(inc);
    return (x,y,z,r);
  }
  static (double,double,double,double) _geo(DateTime t,Orbit o) {
    final earth=_helio(t,_earth), p=_helio(t,o);
    final x=p.$1-earth.$1, y=p.$2-earth.$2, z=p.$3-earth.$3;
    final distance=math.sqrt(x*x+y*y+z*z), lon=norm(deg(math.atan2(y,x)));
    final lat=deg(math.atan2(z,math.sqrt(x*x+y*y)));
    const eps=23.439291;
    final ra=norm(deg(math.atan2(sin(lon)*cos(eps)-math.tan(rad(lat))*sin(eps),cos(lon))));
    final dec=deg(math.asin(sin(lat)*cos(eps)+cos(lat)*sin(eps)*sin(lon)));
    return (lon,ra,dec,distance);
  }
  static List<Planet> planets(DateTime t) {
    final s=sun(t);
    return _orbits.map((o) {
      final now=_geo(t,o), prev=_geo(t.subtract(const Duration(days:1)),o);
      final delta=norm(now.$1-prev.$1), signed=delta>180?delta-360:delta;
      final elong=math.min(norm(now.$1-s.longitude),norm(s.longitude-now.$1));
      return Planet(o.name,o.symbol,now.$1,now.$2,now.$3,now.$4,elong,signed<0);
    }).toList(growable:false);
  }
  static (DateTime?,DateTime?) sunrise(DateTime day,double lat,double lon,double dec) {
    final s=sun(day.toUtc());
    return riseSet(day,lat,lon,s.ra,s.dec);
  }

  /// Approximate geometric rise/set for any equatorial position.
  /// Uses a standard horizon of -0.566 degrees and mean sidereal rotation.
  static (DateTime?,DateTime?) riseSet(DateTime day,double lat,double lon,double ra,double dec) {
    final latitude=rad(lat), declination=rad(dec), horizon=rad(-.566);
    final denominator=math.cos(latitude)*math.cos(declination);
    if(denominator.abs()<1e-9)return (null,null);
    final hourCos=(math.sin(horizon)-math.sin(latitude)*math.sin(declination))/denominator;
    if(hourCos < -1 || hourCos > 1)return (null,null);
    final hourAngle=deg(math.acos(hourCos));
    final midnight=DateTime.utc(day.year,day.month,day.day);
    final dayNumber=jd(midnight)-2451545.0;
    final t=dayNumber/36525;
    final gmst=norm(280.46061837+360.98564736629*dayNumber+
      .000387933*t*t-t*t*t/38710000);
    final localSidereal=norm(gmst+lon);
    final transitHours=norm(ra-localSidereal)/15.0410686;
    final transit=midnight.add(Duration(seconds:(transitHours*3600).round()));
    final half=Duration(seconds:(hourAngle/15.0410686*3600).round());
    return (transit.subtract(half).toLocal(),transit.add(half).toLocal());
  }
  static String hours(double degrees) {
    final m=(norm(degrees)/15*60).round()%(24*60);
    return (m~/60).toString()+'h '+(m%60).toString().padLeft(2,'0')+'m';
  }
}
class Solar {
  const Solar(this.longitude,this.ra,this.dec,this.au,this.equationOfTime);
  final double longitude,ra,dec,au,equationOfTime;
}
class Moon {
  const Moon(this.longitude,this.ra,this.dec,this.km);
  final double longitude,ra,dec,km;
}
class Planet {
  const Planet(this.name,this.symbol,this.longitude,this.ra,this.dec,this.au,this.elongation,this.retrograde);
  final String name,symbol;
  final double longitude,ra,dec,au,elongation;
  final bool retrograde;
}
class Orbit {
  const Orbit(this.name,this.symbol,this.a,this.e,this.i,this.l,this.peri,this.node,
    this.da,this.de,this.di,this.dl,this.dperi,this.dnode);
  final String name,symbol;
  final double a,e,i,l,peri,node,da,de,di,dl,dperi,dnode;
}
