import 'package:flutter/material.dart';
import '../../core/constants/app_dimensions.dart';
import '../experience/luma_screen_experience.dart';

/// Educational solar-system explorer. Selection state is shared by both modes.
class PlanetsScreen extends StatefulWidget {
  const PlanetsScreen({super.key});
  @override
  State<PlanetsScreen> createState() => _PlanetsScreenState();
}

class _PlanetsScreenState extends State<PlanetsScreen> {
  String _selectedId = 'earth';
  _PlanetKind _kind = _PlanetKind.all;

  _Planet get _selected => _planets.firstWhere((p) => p.id == _selectedId);
  List<_Planet> get _visible => _planets.where((p) =>
      _kind == _PlanetKind.all || p.kind == _kind).toList(growable: false);

  @override
  Widget build(BuildContext context) => LumaScreenExperience(
    screenId: 'planets_screen',
    lumaContentBuilder: (lumaContext) => _lumaContent(lumaContext),
    child: Scaffold(
      appBar: AppBar(
        title: const Text('علم الكواكب'),
        actions: [IconButton(
          tooltip: 'ما علم الكواكب؟',
          onPressed: () => _showScience(context),
          icon: const Icon(Icons.info_outline_rounded),
        )],
      ),
      body: ListView(
        key: const PageStorageKey<String>('planets-fixed-scroll'),
        padding: const EdgeInsets.all(AppDimensions.paddingMedium),
        children: [
          _intro(context, false),
          const SizedBox(height: 16),
          _filters(context, false),
          const SizedBox(height: 12),
          _grid(context, false),
          const SizedBox(height: 16),
          _details(context, false),
          const SizedBox(height: 16),
          _concepts(context, false),
          const SizedBox(height: 16),
          _scienceNote(context, false),
          const SizedBox(height: 28),
        ],
      ),
    ),
  );

  Widget _lumaContent(BuildContext context) => ColoredBox(
    color: const Color(0xFF0B1424),
    child: SingleChildScrollView(
      key: const PageStorageKey<String>('planets-luma-scroll'),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _intro(context, true),
        const SizedBox(height: 12),
        _filters(context, true),
        const SizedBox(height: 10),
        _grid(context, true),
        const SizedBox(height: 12),
        _details(context, true),
        const SizedBox(height: 12),
        _concepts(context, true),
        const SizedBox(height: 12),
        _scienceNote(context, true),
      ]),
    ),
  );

  Color _fg(BuildContext c, bool luma) =>
      luma ? const Color(0xFFF4F6FF) : Theme.of(c).colorScheme.onSurface;
  Color _panel(BuildContext c, bool luma) =>
      luma ? const Color(0xFF14243A) : Theme.of(c).colorScheme.surface;

  Widget _intro(BuildContext c, bool luma) {
    final fg = _fg(c, luma);
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _panel(c, luma),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF79C9F2).withOpacity(.32)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.public_rounded, color: Color(0xFF79C9F2), size: 25),
          const SizedBox(width: 8),
          Expanded(child: Text('رحلة عبر النظام الشمسي',
            style: TextStyle(color: fg, fontSize: 17, fontWeight: FontWeight.bold))),
          const _Pill('8 كواكب', Color(0xFF4DB6AC)),
        ]),
        const SizedBox(height: 8),
        Text('استكشف الكواكب الثمانية وخصائصها الفيزيائية ومداراتها، وقارن بين العوالم الصخرية والعمالقة الغازية والجليدية.',
          style: TextStyle(color: fg.withOpacity(.76), height: 1.55, fontSize: 12)),
        if (luma) ...[
          const SizedBox(height: 10),
          const _Notice(icon: Icons.touch_app_rounded,
              text: 'مرصد LUMA: اختر كوكباً من البطاقات لعرض بياناته، أو صفِّ القائمة حسب نوعه. مرّر للأسفل لاكتشاف المفاهيم والشرح العلمي.'),
        ],
        const SizedBox(height: 10),
        const _Notice(icon: Icons.wb_sunny_rounded, text: 'الشمس نجم مركز النظام الشمسي، وليست كوكباً.'),
      ]),
    );
  }

  Widget _filters(BuildContext c, bool luma) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('تصنيف الكواكب', style: TextStyle(color: _fg(c,luma), fontWeight: FontWeight.bold)),
      const SizedBox(height: 7),
      Wrap(spacing: 6, runSpacing: 5, children: _PlanetKind.values.map((kind) {
        final selected = _kind == kind;
        return ChoiceChip(
          label: Text(kind.label),
          selected: selected,
          onSelected: (_) => setState(() => _kind = kind),
          selectedColor: const Color(0xFF79C9F2),
          backgroundColor: luma ? const Color(0xFF17283D) : null,
          labelStyle: TextStyle(
            color: selected ? const Color(0xFF071321) : _fg(c,luma),
            fontSize: 11, fontWeight: FontWeight.w600),
          visualDensity: VisualDensity.compact,
        );
      }).toList()),
    ],
  );

  Widget _grid(BuildContext c, bool luma) => GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemCount: _visible.length,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2, mainAxisSpacing: 8, crossAxisSpacing: 8,
      childAspectRatio: 1.28,
    ),
    itemBuilder: (context, i) {
      final p = _visible[i];
      final selected = p.id == _selectedId;
      return Material(
        color: _panel(c,luma),
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: () => setState(() => _selectedId = p.id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: p.color.withOpacity(selected ? 1 : .35), width: selected ? 2 : 1),
              gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft,
                colors: [p.color.withOpacity(.22), _panel(c,luma)]),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                _Orb(p.color, 30),
                const Spacer(),
                if (selected) Icon(Icons.check_circle, color: p.color, size: 17),
              ]),
              const Spacer(),
              Text(p.name, style: TextStyle(color: _fg(c,luma), fontSize: 15, fontWeight: FontWeight.bold)),
              Text(p.kind.label, style: TextStyle(color: _fg(c,luma).withOpacity(.68), fontSize: 10)),
            ]),
          ),
        ),
      );
    },
  );

  Widget _details(BuildContext c, bool luma) {
    final p = _selected;
    final fg = _fg(c,luma);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _panel(c,luma),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.color.withOpacity(.6)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _Orb(p.color, 44),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name, style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.bold)),
            Text(p.kind.label + ' • ' + p.position, style: TextStyle(color: fg.withOpacity(.68), fontSize: 10)),
          ])),
        ]),
        const SizedBox(height: 11),
        Text(p.description, style: TextStyle(color: fg, height: 1.55, fontSize: 12)),
        const SizedBox(height: 12),
        Text('الخصائص الأساسية', style: TextStyle(color: p.color, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(spacing: 7, runSpacing: 7, children: [
          _Fact('القطر',p.diameter,luma),
          _Fact('البعد عن الشمس',p.distance,luma),
          _Fact('السنة الكوكبية',p.year,luma),
          _Fact('الدوران المحوري',p.day,luma),
        ]),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: p.color.withOpacity(.12), borderRadius: BorderRadius.circular(11)),
          child: Text('معلومة مميزة: ' + p.highlight, style: TextStyle(color: fg, fontSize: 11, height: 1.5)),
        ),
      ]),
    );
  }

  Widget _concepts(BuildContext c, bool luma) {
    final fg = _fg(c,luma);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: _panel(c,luma), borderRadius: BorderRadius.circular(17)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('مفاتيح فهم النظام الشمسي', style: TextStyle(color: fg, fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 9),
        _Concept(Icons.route,'المدار','المسار الذي يسلكه الجسم حول الشمس بفعل الجاذبية.',fg),
        _Concept(Icons.straighten,'الوحدة الفلكية','متوسط المسافة بين الأرض والشمس: نحو 149.6 مليون كيلومتر.',fg),
        _Concept(Icons.rotate_right,'الدوران المحوري','حركة الكوكب حول محوره، ومنها نحسب طول اليوم.',fg),
        _Concept(Icons.timelapse,'السنة الكوكبية','المدة اللازمة لإكمال دورة واحدة حول الشمس.',fg),
      ]),
    );
  }

  Widget _scienceNote(BuildContext c, bool luma) {
    final fg = _fg(c,luma);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _panel(c,luma),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFF79C9F2).withOpacity(.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.science_rounded,color: Color(0xFF79C9F2)),
          const SizedBox(width: 8),
          Expanded(child: Text('العلم والموروث التاريخي',style: TextStyle(color: fg,fontWeight: FontWeight.bold))),
        ]),
        const SizedBox(height: 8),
        Text('الأقطار والمدارات والدوران خصائص فلكية قابلة للقياس. أما ربط الكواكب بالتأثيرات الشخصية أو الطبائع أو الحظ فهو من تاريخ التنجيم، وليس حقيقة علمية مثبتة.',
          style: TextStyle(color: fg.withOpacity(.78),fontSize: 11,height: 1.55)),
        TextButton.icon(
          onPressed: () => _showScience(c),
          icon: const Icon(Icons.menu_book_rounded,size: 17),
          label: const Text('شرح علم الكواكب'),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFF79C9F2)),
        ),
      ]),
    );
  }

  void _showScience(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min,crossAxisAlignment: CrossAxisAlignment.start,children: [
          Text('ما المقصود بعلم الكواكب؟',style: Theme.of(sheet).textTheme.titleLarge),
          const SizedBox(height: 12),
          const Text('يدرس علم الكواكب نشأة الكواكب وأقمارها وأغلفتها الجوية وتضاريسها وداخلها ومداراتها، بالاعتماد على الرصد والقياسات والمركبات الفضائية والنماذج الفيزيائية. ولا يثبت أن مواقع الكواكب تحدد شخصية الإنسان أو أحداث حياته.',style: TextStyle(height: 1.65)),
          const SizedBox(height: 10),
          const Text('القيم المعروضة تقريبية لأغراض التعلم وقد تختلف باختلاف مرجع القياس والتعريف المستخدم.',style: TextStyle(fontSize: 11,height: 1.5)),
        ]),
      ),
    ),
  );
}

enum _PlanetKind {
  all('الكل'), rocky('صخرية'), gas('عملاقة غازية'), ice('عملاقة جليدية');
  const _PlanetKind(this.label);
  final String label;
}

class _Planet {
  const _Planet(this.id,this.name,this.kind,this.position,this.color,this.diameter,this.distance,this.year,this.day,this.description,this.highlight);
  final String id,name,position,diameter,distance,year,day,description,highlight;
  final _PlanetKind kind;
  final Color color;
}

const _planets = <_Planet>[
  _Planet('mercury','عطارد',_PlanetKind.rocky,'الأول من الشمس',Color(0xFFB8A99A),'4,879 كم','0.39 وحدة فلكية','88 يوماً أرضياً','58.6 يوماً أرضياً','أصغر الكواكب وأقربها إلى الشمس. سطحه كثير الفوهات وغلافه الخارجي رقيق جداً.','ليس أكثر الكواكب حرارة؛ فالزهرة أشد حرارة بسبب غلافه الجوي الكثيف.'),
  _Planet('venus','الزهرة',_PlanetKind.rocky,'الثاني من الشمس',Color(0xFFE6B66F),'12,104 كم','0.72 وحدة فلكية','224.7 يوماً أرضياً','243 يوماً أرضياً','عالم شديد السخونة تحيط به سحب كثيفة غنية بثاني أكسيد الكربون، ودورانه المحوري بطيء وعكسي.','يمتلك أعلى متوسط حرارة سطحية بين الكواكب بسبب الاحتباس الحراري الجامح.'),
  _Planet('earth','الأرض',_PlanetKind.rocky,'الثالث من الشمس',Color(0xFF4FA9E8),'12,742 كم','1 وحدة فلكية','365.25 يوماً','23 ساعة و56 دقيقة','موطن الحياة المعروف حتى الآن. يحتوي على ماء سائل مستقر وغلاف جوي ينظم حرارته، وله قمر طبيعي واحد.','نحو 71٪ من سطح الأرض مغطى بالماء.'),
  _Planet('mars','المريخ',_PlanetKind.rocky,'الرابع من الشمس',Color(0xFFE27659),'6,779 كم','1.52 وحدة فلكية','687 يوماً أرضياً','24 ساعة و37 دقيقة','كوكب أحمر بسبب أكاسيد الحديد في تربته، وتظهر عليه آثار جيولوجية لوجود ماء سائل قديماً.','يضم جبل أوليمبوس، أكبر بركان معروف في النظام الشمسي.'),
  _Planet('jupiter','المشتري',_PlanetKind.gas,'الخامس من الشمس',Color(0xFFD5A77E),'139,820 كم','5.20 وحدة فلكية','11.86 سنة أرضية','نحو 9 ساعات و56 دقيقة','أكبر الكواكب، ويتكون أساساً من الهيدروجين والهيليوم وتظهر في غلافه أحزمة وعواصف هائلة.','البقعة الحمراء العظيمة عاصفة ضخمة رُصدت منذ قرون.'),
  _Planet('saturn','زحل',_PlanetKind.gas,'السادس من الشمس',Color(0xFFE5CB8B),'116,460 كم','9.58 وحدة فلكية','29.45 سنة أرضية','نحو 10 ساعات و33 دقيقة','عملاق غازي مشهور بحلقاته الواسعة المكوّنة من جليد وصخور وغبار.','حلقاته واسعة جداً لكنها رقيقة نسبياً وتتكون من جسيمات كثيرة.'),
  _Planet('uranus','أورانوس',_PlanetKind.ice,'السابع من الشمس',Color(0xFF82D5D4),'50,724 كم','19.2 وحدة فلكية','84 سنة أرضية','نحو 17 ساعة و14 دقيقة','عملاق جليدي غني بالميثان، يبدو أزرق مخضراً ومحور دورانه مائل بشدة.','يميل محوره بنحو 98 درجة، فيبدو كأنه يدور على جانبه.'),
  _Planet('neptune','نبتون',_PlanetKind.ice,'الثامن من الشمس',Color(0xFF527DEB),'49,244 كم','30.05 وحدة فلكية','164.8 سنة أرضية','نحو 16 ساعة','أبعد الكواكب عن الشمس، وهو عالم بارد وعاصف تهب في غلافه الجوي رياح شديدة.','يحتاج إلى نحو 165 سنة أرضية ليكمل دورة حول الشمس.'),
];

class _Orb extends StatelessWidget {
  const _Orb(this.color,this.size);
  final Color color; final double size;
  @override
  Widget build(BuildContext context) => Container(
    width:size,height:size,
    decoration:BoxDecoration(shape:BoxShape.circle,
      gradient:RadialGradient(center:const Alignment(-.3,-.35),colors:[color,color.withOpacity(.35)]),
      border:Border.all(color:color.withOpacity(.85)),
      boxShadow:[BoxShadow(color:color.withOpacity(.2),blurRadius:10)]),
    child: Icon(Icons.circle,color:Colors.white.withOpacity(.8),size:size*.34),
  );
}

class _Pill extends StatelessWidget {
  const _Pill(this.label,this.color);
  final String label; final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),
    decoration:BoxDecoration(color:color.withOpacity(.15),borderRadius:BorderRadius.circular(20),border:Border.all(color:color.withOpacity(.5))),
    child:Text(label,style:TextStyle(color:color,fontSize:10,fontWeight:FontWeight.bold)),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon,required this.text});
  final IconData icon; final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding:const EdgeInsets.all(10),
    decoration:BoxDecoration(color:const Color(0xFF263B53),borderRadius:BorderRadius.circular(11)),
    child:Row(children:[Icon(icon,color:const Color(0xFFFFC86A),size:19),const SizedBox(width:8),Expanded(child:Text(text,style:const TextStyle(color:Color(0xFFEAF2FF),fontSize:11)))]),
  );
}

class _Fact extends StatelessWidget {
  const _Fact(this.label,this.value,this.luma);
  final String label,value; final bool luma;
  @override
  Widget build(BuildContext context) => Container(
    constraints:const BoxConstraints(minWidth:112),
    padding:const EdgeInsets.all(9),
    decoration:BoxDecoration(color:luma?const Color(0xFF20364F):Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(10)),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(label,style:TextStyle(color:(luma?Colors.white:Theme.of(context).colorScheme.onSurface).withOpacity(.65),fontSize:9)),
      const SizedBox(height:4),
      Text(value,style:TextStyle(color:luma?Colors.white:Theme.of(context).colorScheme.onSurface,fontSize:10,fontWeight:FontWeight.bold)),
    ]),
  );
}

class _Concept extends StatelessWidget {
  const _Concept(this.icon,this.title,this.description,this.foreground);
  final IconData icon; final String title,description; final Color foreground;
  @override
  Widget build(BuildContext context) => Padding(
    padding:const EdgeInsets.symmetric(vertical:6),
    child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Icon(icon,color:const Color(0xFF79C9F2),size:18),const SizedBox(width:8),
      Expanded(child:Text('$title: $description',style:TextStyle(color:foreground.withOpacity(.8),fontSize:11,height:1.45))),
    ]),
  );
}
