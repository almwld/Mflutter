import 'dart:math' as math;
import '../experience/luma_screen_experience.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';

/// علم العناصر: العرض الثابت يبقى مرجعاً، بينما يقدم LUMA تجربة استكشاف
/// مستقلة مرتبطة بالمحتوى وليست مجرد طبقة رسوم خلفية.
class ElementsScreen extends StatelessWidget {
  const ElementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LumaScreenExperience(
      screenId: 'elements_screen',
      lumaContentBuilder: (_) => const _ElementLumaExplorer(),
      child: Scaffold(
        backgroundColor: AppColors.backgroundDark,
        appBar: AppBar(
          backgroundColor: AppColors.primaryNavy,
          title: const Text('علم العناصر',
              style: TextStyle(fontFamily: 'Amiri', fontSize: 24)),
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppDimensions.paddingMedium),
          children: const [
            _SymbolicNotice(),
            SizedBox(height: 16),
            _FixedElementCard(name: 'النار', subtitle: 'العنصر الأول',
                description: 'الصفة الرمزية: الحرارة واليبوس', color: Color(0xFFFF7043),
                icon: Icons.local_fire_department),
            _FixedElementCard(name: 'الماء', subtitle: 'العنصر الثاني',
                description: 'الصفة الرمزية: الرطوبة والبرودة', color: Color(0xFF42A5F5),
                icon: Icons.water_drop),
            _FixedElementCard(name: 'التراب', subtitle: 'العنصر الثالث',
                description: 'الصفة الرمزية: اليبوسة والبرودة', color: Color(0xFFB58A62),
                icon: Icons.landscape),
            _FixedElementCard(name: 'الهواء', subtitle: 'العنصر الرابع',
                description: 'الصفة الرمزية: الحرارة والرطوبة', color: Color(0xFF90A4AE),
                icon: Icons.air),
            _FixedElementCard(name: 'الروح', subtitle: 'مفهوم رمزي خامس',
                description: 'تصور معنوي في بعض التصنيفات، وليس عنصراً مادياً خامساً',
                color: Color(0xFFD6B56D), icon: Icons.auto_awesome),
            SizedBox(height: 18),
            _FixedRelations(),
          ],
        ),
      ),
    );
  }
}

class _ElementInfo {
  const _ElementInfo({
    required this.name, required this.subtitle, required this.color,
    required this.icon, required this.symbol, required this.description,
    required this.motion, required this.traits, required this.relations,
  });
  final String name, subtitle, symbol, description, motion, traits, relations;
  final Color color;
  final IconData icon;
}

const _elements = <_ElementInfo>[
  _ElementInfo(
    name: 'النار', subtitle: 'الحركة الصاعدة والتحول', color: Color(0xFFFF7043),
    icon: Icons.local_fire_department, symbol: '△',
    description: 'في التصور الطبيعي والفلسفي القديم، ارتبطت النار بالحرارة واليبوسة وبفكرة التحول؛ وهي هنا قراءة تاريخية رمزية لا وصف كيميائي.',
    motion: 'تبدأ الجزيئات من قاعدة المشهد، ثم ترتفع في مسارات متعرجة وتتفرق كشرارات. اضغط على المشهد لإطلاق نبضة ضوئية قصيرة.',
    traits: 'الحرارة • اليبوسة • الصعود • التحول',
    relations: 'تُعرض النار والماء في المخططات القديمة كصورتين متقابلتين رمزياً، ويُستخدم الهواء في وصف الاشتعال والانتشار.',
  ),
  _ElementInfo(
    name: 'الماء', subtitle: 'التدفق والتكيف', color: Color(0xFF42A5F5),
    icon: Icons.water_drop, symbol: '▽',
    description: 'يمثل الماء في التصنيف الرباعي البرودة والرطوبة، ويرتبط بالتدفق والتشكل بحسب الوعاء. هذا وصف رمزي تاريخي وليس نموذجاً علمياً حديثاً.',
    motion: 'تتحرك حلقات متتابعة من المركز إلى الأطراف، وتتداخل موجات ناعمة. اسحب إصبعك لتغيير مركز التموج مؤقتاً.',
    traits: 'البرودة • الرطوبة • التدفق • التكيف',
    relations: 'يُقابل الماء النار في بعض جداول الطبائع القديمة، وتظهر صلته بالتراب ضمن صور الامتزاج والتشكل.',
  ),
  _ElementInfo(
    name: 'التراب', subtitle: 'الثبات والبنية', color: Color(0xFFB58A62),
    icon: Icons.landscape, symbol: '□',
    description: 'يرمز التراب إلى الثبات واليبوسة والبرودة في بعض النظم الفلسفية القديمة، ويُستعمل لتوضيح فكرة الكثافة والاستقرار.',
    motion: 'تتجمع النقاط حول نواة، ثم تنتظم في طبقات متدرجة. المس نقاط الطبقات لمشاهدة إبرازها بالتتابع.',
    traits: 'البرودة • اليبوسة • الثبات • الكثافة',
    relations: 'تصف بعض التصورات علاقة التراب بالماء من خلال التماسك والتشكل، وبالنار من خلال التجفيف والتحول.',
  ),
  _ElementInfo(
    name: 'الهواء', subtitle: 'الانتشار والحركة', color: Color(0xFF90A4AE),
    icon: Icons.air, symbol: '○',
    description: 'يرتبط الهواء في التصنيف الرباعي بالحرارة والرطوبة، ويُستخدم رمزاً للانتشار والخفة والحركة بين الأجسام.',
    motion: 'تنساب خيوط منحنية عبر مساحة العرض، وتتغير اتجاهاتها مع حركة الإصبع، لتوضيح الانتشار والتيارات.',
    traits: 'الحرارة • الرطوبة • الخفة • الانتشار',
    relations: 'يظهر الهواء في التصورات القديمة وسيطاً للحركة والانتشار، ويرتبط بالنار في وصف الاشتعال.',
  ),
  _ElementInfo(
    name: 'الروح', subtitle: 'مفهوم معنوي في بعض النظم', color: Color(0xFFD6B56D),
    icon: Icons.auto_awesome, symbol: '✧',
    description: 'أُدرجت الروح في بعض التصنيفات الرمزية بوصفها مفهوماً معنوياً أو مبدأً للحياة، لكنها ليست جزءاً من العناصر الطبيعية الأربعة في النموذج الكلاسيكي الشائع.',
    motion: 'تتكون هالة من نقاط متباعدة حول مركز مضيء، وتدور المدارات ببطء للدلالة البصرية على الترابط لا على ظاهرة قابلة للقياس.',
    traits: 'المعنى • الحياة • الترابط • الرمز',
    relations: 'تُشرح علاقتها بالعناصر الأربعة بوصفها علاقة فكرية في بعض الموروثات، لا تفاعلاً مادياً أو قانوناً علمياً.',
  ),
];

class _ElementLumaExplorer extends StatefulWidget {
  const _ElementLumaExplorer();

  @override
  State<_ElementLumaExplorer> createState() => _ElementLumaExplorerState();
}

class _ElementLumaExplorerState extends State<_ElementLumaExplorer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  int _selected = 0;
  int _chapter = 0;
  Offset _touch = Offset.zero;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(vsync: this, duration: const Duration(seconds: 18))
      ..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _motion.stop();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = _elements[_selected];
    final pages = <String>[item.description, item.traits, item.relations, item.motion];
    final labels = <String>['التعريف', 'الصفات', 'العلاقات', 'شرح الحركة'];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: LayoutBuilder(builder: (context, constraints) {
        final compact = constraints.maxWidth < 390;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SymbolicNotice(),
              const SizedBox(height: 14),
              Text('مختبر العناصر',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withOpacity(.68),
                  fontSize: 12, letterSpacing: 2)),
              const SizedBox(height: 6),
              const Text('اختر عنصراً لاستكشاف بنيته الرمزية',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 19,
                  fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 7,
                runSpacing: 8,
                children: List.generate(_elements.length, (index) {
                  final e = _elements[index];
                  final active = index == _selected;
                  return ChoiceChip(
                    selected: active,
                    onSelected: (_) => setState(() {
                      _selected = index;
                      _chapter = 0;
                      _touch = Offset.zero;
                    }),
                    avatar: Icon(e.icon, size: 17, color: active ? Colors.black : e.color),
                    label: Text(e.name),
                    selectedColor: e.color,
                    backgroundColor: const Color(0xCC14243A),
                    labelStyle: TextStyle(color: active ? Colors.black : Colors.white,
                      fontWeight: FontWeight.w600),
                    side: BorderSide(color: e.color.withOpacity(active ? .9 : .35)),
                  );
                }),
              ),
              const SizedBox(height: 14),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => setState(() => _touch = d.localPosition),
                onPanUpdate: (d) => setState(() => _touch = d.localPosition),
                onPanEnd: (_) => setState(() => _touch = Offset.zero),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 420),
                  height: compact ? 210 : 238,
                  decoration: BoxDecoration(
                    color: const Color(0x99101E32),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: item.color.withOpacity(.55)),
                    boxShadow: [BoxShadow(color: item.color.withOpacity(.13),
                      blurRadius: 28, spreadRadius: 1)],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: Stack(fit: StackFit.expand, children: [
                      AnimatedBuilder(
                        animation: _motion,
                        builder: (_, __) => CustomPaint(
                          painter: _ElementMotionPainter(
                            progress: _motion.value, color: item.color,
                            index: _selected, touch: _touch,
                          ),
                        ),
                      ),
                      Center(child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 450),
                            transitionBuilder: (child, animation) =>
                              ScaleTransition(scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack), child: FadeTransition(opacity: animation, child: child)),
                            child: Icon(item.icon, key: ValueKey(_selected),
                              size: 48, color: item.color),
                          ),
                          const SizedBox(height: 6),
                          Text(item.name, style: TextStyle(color: Colors.white,
                            fontSize: 25, fontWeight: FontWeight.bold,
                            shadows: [Shadow(color: item.color.withOpacity(.8), blurRadius: 18)])),
                          Text(item.subtitle, style: TextStyle(color: Colors.white.withOpacity(.7), fontSize: 12)),
                        ],
                      )),
                      Positioned(bottom: 10, left: 12, right: 12,
                        child: Text('المس المشهد أو اسحب داخله لاستكشاف الحركة',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white.withOpacity(.55), fontSize: 10))),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: List.generate(labels.length, (index) => ChoiceChip(
                  label: Text(labels[index]),
                  selected: _chapter == index,
                  onSelected: (_) => setState(() => _chapter = index),
                  selectedColor: item.color.withOpacity(.9),
                  backgroundColor: const Color(0x99101E32),
                  labelStyle: TextStyle(color: _chapter == index ? Colors.black : Colors.white,
                    fontSize: 11, fontWeight: FontWeight.w600),
                  side: BorderSide(color: item.color.withOpacity(.28)),
                )),
              ),
              const SizedBox(height: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                child: Container(
                  key: ValueKey('$_selected-$_chapter'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xCC101D31),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: item.color.withOpacity(.35)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(Icons.auto_stories, color: item.color, size: 18),
                      const SizedBox(width: 8),
                      Text(labels[_chapter], style: TextStyle(color: item.color,
                        fontWeight: FontWeight.bold, fontSize: 15)),
                    ]),
                    const SizedBox(height: 9),
                    Text(pages[_chapter], style: const TextStyle(
                      color: Colors.white, height: 1.8, fontSize: 13)),
                    if (_chapter == 3) ...[
                      const SizedBox(height: 10),
                      Text('طريقة التفاعل', style: TextStyle(color: item.color, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      const Text('المس أو اسحب داخل المشهد؛ تتغير نقطة التأثير وتستجيب الجسيمات والمسارات للحركة.',
                        style: TextStyle(color: Colors.white70, height: 1.6, fontSize: 12)),
                    ],
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: OutlinedButton.icon(
                  onPressed: _selected > 0 ? () => setState(() { _selected--; _chapter = 0; }) : null,
                  icon: const Icon(Icons.chevron_right),
                  label: const Text('السابق'),
                )),
                const SizedBox(width: 10),
                Expanded(child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: item.color, foregroundColor: Colors.black),
                  onPressed: _selected < _elements.length - 1
                    ? () => setState(() { _selected++; _chapter = 0; })
                    : () => setState(() { _selected = 0; _chapter = 0; }),
                  icon: const Icon(Icons.explore),
                  label: Text(_selected == _elements.length - 1 ? 'إعادة الجولة' : 'العنصر التالي'),
                )),
              ]),
              const SizedBox(height: 8),
              Text('النموذج الرباعي تصنيف فلسفي تاريخي؛ لا يمثل الجدول الدوري أو تفسيراً علمياً حديثاً للمادة.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withOpacity(.48), fontSize: 10, height: 1.6)),
            ],
          ),
        );
      }),
    );
  }
}

class _ElementMotionPainter extends CustomPainter {
  const _ElementMotionPainter({required this.progress, required this.color,
    required this.index, required this.touch});
  final double progress;
  final Color color;
  final int index;
  final Offset touch;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final center = Offset(size.width / 2, size.height / 2);
    final p = Paint()..style = PaintingStyle.stroke..strokeWidth = 1;
    for (var ring = 1; ring <= 3; ring++) {
      p.color = color.withOpacity(.10 + ring * .035);
      canvas.drawOval(Rect.fromCenter(center: center,
        width: size.width * (.24 + ring * .19),
        height: size.height * (.18 + ring * .19)), p);
    }
    final focus = touch == Offset.zero ? center : touch;
    final fill = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 24; i++) {
      final phase = progress * math.pi * 2 + i * math.pi * 2 / 24;
      final radiusX = size.width * (.12 + (i % 4) * .055);
      final radiusY = size.height * (.12 + (i % 3) * .065);
      Offset point;
      if (index == 0) {
        point = Offset(center.dx + math.sin(phase * 1.7) * radiusX,
          center.dy + math.cos(phase * 1.2) * radiusY - ((progress * 50 + i * 9) % 72));
      } else if (index == 1) {
        point = center + Offset(math.cos(phase) * radiusX * 1.5,
          math.sin(phase * 1.25) * radiusY * 1.5);
      } else if (index == 2) {
        final layer = (i % 4) * 12.0;
        point = center + Offset(math.cos(phase) * (radiusX + layer),
          math.sin(phase) * (radiusY + layer * .5));
      } else if (index == 3) {
        point = Offset((i * 37.0 + progress * size.width * .8) % size.width,
          center.dy + math.sin(phase * 1.4) * radiusY);
      } else {
        point = center + Offset(math.cos(phase * .7) * radiusX * 1.6,
          math.sin(phase * .7) * radiusY * 1.6);
      }
      final distance = (point - focus).distance;
      fill.color = color.withOpacity((.25 + .55 * (1 - (distance / size.width).clamp(0, 1))).clamp(.2, .8).toDouble());
      canvas.drawCircle(point, index == 2 ? 2.2 : 1.7, fill);
      if (i % 3 == 0) {
        p.color = color.withOpacity(.12);
        canvas.drawLine(point, focus, p);
      }
    }
    final glow = Paint()..shader = RadialGradient(colors: [
      color.withOpacity(.20), color.withOpacity(.02), Colors.transparent,
    ]).createShader(Rect.fromCircle(center: focus, radius: size.width * .34));
    canvas.drawCircle(focus, size.width * .34, glow);
  }

  @override
  bool shouldRepaint(covariant _ElementMotionPainter old) =>
    old.progress != progress || old.color != color || old.index != index || old.touch != touch;
}

class _SymbolicNotice extends StatelessWidget {
  const _SymbolicNotice();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0x221FA6A0),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0x553CAEA7))),
    child: const Text(
      'تنبيه معرفي: المعاني هنا تصنيفات رمزية وفلسفية تاريخية. لا تصف العناصر الكيميائية ولا تثبت خصائص فيزيائية أو تنبؤات.',
      textAlign: TextAlign.center,
      style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.6)),
  );
}

class _FixedElementCard extends StatelessWidget {
  const _FixedElementCard({required this.name, required this.subtitle,
    required this.description, required this.color, required this.icon});
  final String name, subtitle, description;
  final Color color;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(color: color.withOpacity(.10),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: color.withOpacity(.35))),
    child: ListTile(
      contentPadding: const EdgeInsets.all(12),
      leading: CircleAvatar(backgroundColor: color.withOpacity(.18),
        child: Icon(icon, color: color)),
      title: Text(name, style: TextStyle(fontFamily: 'Amiri', fontSize: 22,
        fontWeight: FontWeight.bold, color: color)),
      subtitle: Text('$subtitle\n$description',
        style: const TextStyle(color: Colors.white70, height: 1.5)),
    ),
  );
}

class _FixedRelations extends StatelessWidget {
  const _FixedRelations();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.primaryNavy.withOpacity(.3),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.gold.withOpacity(.3))),
    child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('الروابط في التصنيف الرمزي', style: TextStyle(fontFamily: 'Amiri',
        fontSize: 19, color: AppColors.gold, fontWeight: FontWeight.bold)),
      SizedBox(height: 8),
      Text('النار ↔ الماء: تقابل رمزي في بعض جداول الطبائع',
        style: TextStyle(color: Colors.white70, height: 1.7)),
      Text('التراب ↔ الماء: التماسك والتشكل في الوصف القديم',
        style: TextStyle(color: Colors.white70, height: 1.7)),
      Text('الهواء ↔ النار: الانتشار والاشتعال في بعض التصورات',
        style: TextStyle(color: Colors.white70, height: 1.7)),
      Text('الروح: مفهوم معنوي أُضيف في بعض النظم، وليس عنصراً مادياً خامساً',
        style: TextStyle(color: Colors.white70, height: 1.7)),
    ]),
  );
}
