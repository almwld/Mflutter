import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../experience/luma_screen_experience.dart';
import '../experience/luma_template_catalog.dart';
import 'zodiac_astronomy_panel.dart';

/// استكشاف دائرة الأبراج بوصفها تصنيفاً تاريخياً/تنجيمياً رمزياً.
class ZodiacScreen extends StatefulWidget {
  const ZodiacScreen({super.key});

  @override
  State<ZodiacScreen> createState() => _ZodiacScreenState();
}

class _ZodiacScreenState extends State<ZodiacScreen> {
  static const List<_ZodiacSign> _signs = <_ZodiacSign>[
    _ZodiacSign(name: 'الحمل', symbol: '♈', element: 'النار', modality: 'أساسي', range: '21 مارس – 19 أبريل', season: 'بداية الربيع في التقسيم الاستوائي'),
    _ZodiacSign(name: 'الثور', symbol: '♉', element: 'التراب', modality: 'ثابت', range: '20 أبريل – 20 مايو', season: 'منتصف الربيع في التقسيم الاستوائي'),
    _ZodiacSign(name: 'الجوزاء', symbol: '♊', element: 'الهواء', modality: 'متغير', range: '21 مايو – 20 يونيو', season: 'نهاية الربيع في التقسيم الاستوائي'),
    _ZodiacSign(name: 'السرطان', symbol: '♋', element: 'الماء', modality: 'أساسي', range: '21 يونيو – 22 يوليو', season: 'بداية الصيف في التقسيم الاستوائي'),
    _ZodiacSign(name: 'الأسد', symbol: '♌', element: 'النار', modality: 'ثابت', range: '23 يوليو – 22 أغسطس', season: 'منتصف الصيف في التقسيم الاستوائي'),
    _ZodiacSign(name: 'العذراء', symbol: '♍', element: 'التراب', modality: 'متغير', range: '23 أغسطس – 22 سبتمبر', season: 'نهاية الصيف في التقسيم الاستوائي'),
    _ZodiacSign(name: 'الميزان', symbol: '♎', element: 'الهواء', modality: 'أساسي', range: '23 سبتمبر – 22 أكتوبر', season: 'بداية الخريف في التقسيم الاستوائي'),
    _ZodiacSign(name: 'العقرب', symbol: '♏', element: 'الماء', modality: 'ثابت', range: '23 أكتوبر – 21 نوفمبر', season: 'منتصف الخريف في التقسيم الاستوائي'),
    _ZodiacSign(name: 'القوس', symbol: '♐', element: 'النار', modality: 'متغير', range: '22 نوفمبر – 21 ديسمبر', season: 'نهاية الخريف في التقسيم الاستوائي'),
    _ZodiacSign(name: 'الجدي', symbol: '♑', element: 'التراب', modality: 'أساسي', range: '22 ديسمبر – 19 يناير', season: 'بداية الشتاء في التقسيم الاستوائي'),
    _ZodiacSign(name: 'الدلو', symbol: '♒', element: 'الهواء', modality: 'ثابت', range: '20 يناير – 18 فبراير', season: 'منتصف الشتاء في التقسيم الاستوائي'),
    _ZodiacSign(name: 'الحوت', symbol: '♓', element: 'الماء', modality: 'متغير', range: '19 فبراير – 20 مارس', season: 'نهاية الشتاء في التقسيم الاستوائي'),
  ];

  static const List<String> _filters = <String>['الكل', 'النار', 'التراب', 'الهواء', 'الماء'];
  String _activeFilter = 'الكل';
  int _selectedIndex = 0;
  double _wheelRotation = 0;
  double _wheelScale = 1;
  double _wheelStartRotation = 0;
  double _wheelStartScale = 1;

  _ZodiacSign get _selectedSign => _signs[_selectedIndex];

  List<int> get _visibleIndices => List<int>.generate(_signs.length, (i) => i)
      .where((i) => _activeFilter == 'الكل' || _signs[i].element == _activeFilter)
      .toList(growable: false);

  Color _elementColor(String element) {
    switch (element) {
      case 'النار': return Theme.of(context).colorScheme.error;
      case 'التراب': return Theme.of(context).colorScheme.secondary;
      case 'الهواء': return Theme.of(context).colorScheme.primary;
      case 'الماء': return Theme.of(context).colorScheme.tertiary;
      default: return const Color(0xFFB9A7F5);
    }
  }

  void _selectFilter(String filter) {
    setState(() {
      _activeFilter = filter;
      if (filter != 'الكل' && _selectedSign.element != filter) {
        _selectedIndex = _signs.indexWhere((sign) => sign.element == filter);
      }
    });
  }

  void _selectSign(int index) => setState(() => _selectedIndex = index);

  void _showGuide() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('كيف تقرأ هذه الدائرة؟', textDirection: TextDirection.rtl),
        content: const SingleChildScrollView(
          child: Text(
            'تقسم دائرة الأبراج الاستوائية مسار الشمس الظاهري إلى اثني عشر قطاعاً متساوياً، ويرتبط كل قطاع باسم ورمز متداولين في تقاليد التنجيم. وتصنّف الرموز أيضاً ضمن أربعة عناصر وثلاثة أنماط: أساسي وثابت ومتغير.\n\n'
            'هذه التقسيمات تراثية ورمزية وليست قياسات لخصائص الأشخاص. ولا توجد أدلة علمية موثوقة تثبت أن البرج يحدد الشخصية أو يتنبأ بالمستقبل. أما علم الفلك فهو علم رصدي يدرس الأجرام السماوية باستخدام القياس والنماذج الفيزيائية.\n\n'
            'التواريخ المعروضة تقريبية وشائعة في النظام الاستوائي، وقد تختلف حدود الانتقال قليلاً باختلاف السنة والمنطقة الزمنية.',
            textDirection: TextDirection.rtl,
            style: TextStyle(height: 1.65),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('فهمت')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LumaScreenExperience(
      screenId: 'zodiac_screen',
      lumaContentBuilder: (lumaContext) {
        final controller = Provider.of<LumaController?>(lumaContext, listen: false);
        final templateId = controller?.templateForScreen('zodiac_screen') ?? 'zodiac_wheel';
        return _buildExplorer(lumaContext, isLuma: true, templateId: templateId);
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: const Text('علم الأبراج'),
          actions: [
            IconButton(
              tooltip: 'شرح الدائرة والتنبيهات العلمية',
              onPressed: _showGuide,
              icon: const Icon(Icons.info_outline_rounded),
            ),
          ],
        ),
        body: _buildExplorer(context, isLuma: false, templateId: 'zodiac_wheel'),
      ),
    );
  }

  Widget _buildExplorer(
    BuildContext context, {
    required bool isLuma,
    required String templateId,
  }) {
    final colors = Theme.of(context).colorScheme;
    final foreground = isLuma ? const Color(0xFFF2F5FC) : colors.onSurface;
    final muted = isLuma ? const Color(0xFFB7C3D5) : colors.onSurface.withOpacity(.68);
    final panel = isLuma ? const Color(0xFF14243A) : colors.surface;
    final accent = isLuma ? const Color(0xFF91B8FF) : colors.primary;
    final cardsFirst = isLuma && templateId == 'zodiac_sign_cards';

    return ColoredBox(
      color: isLuma ? const Color(0xFF0B1424) : Colors.transparent,
      child: ListView(
        key: PageStorageKey<String>(isLuma ? 'zodiac-luma-scroll' : 'zodiac-fixed-scroll'),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 88),
        children: [
          _buildIntroCard(panel, foreground, muted, accent, isLuma),
          const SizedBox(height: 18),
          if (!cardsFirst) ...[
            _buildElementLegend(foreground, muted, panel),
            const SizedBox(height: 20),
            _buildWheelSection(foreground, accent),
            const SizedBox(height: 18),
            _buildSelectedDetails(foreground, muted, panel, accent),
          ] else ...[
            _buildSelectedDetails(foreground, muted, panel, accent),
          ],
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Text('استكشف الرموز', textDirection: TextDirection.rtl,
                  style: TextStyle(color: foreground, fontSize: 18, fontWeight: FontWeight.w700)),
              ),
              Text('${_visibleIndices.length} من 12', style: TextStyle(color: muted, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _filters.map((filter) {
              final selected = _activeFilter == filter;
              final color = filter == 'الكل' ? accent : _elementColor(filter);
              return ChoiceChip(
                label: Text(filter),
                selected: selected,
                onSelected: (_) => _selectFilter(filter),
                selectedColor: color.withOpacity(.24),
                backgroundColor: panel,
                side: BorderSide(color: selected ? color : muted.withOpacity(.22)),
                labelStyle: TextStyle(color: foreground,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
                showCheckmark: false,
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _visibleIndices.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 230,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 126,
            ),
            itemBuilder: (context, position) {
              final index = _visibleIndices[position];
              final sign = _signs[index];
              return _buildSignCard(
                sign, index,
                selected: index == _selectedIndex,
                color: _elementColor(sign.element),
                foreground: foreground,
                muted: muted,
                panel: panel,
              );
            },
          ),
          if (cardsFirst) ...[
            const SizedBox(height: 20),
            _buildElementLegend(foreground, muted, panel),
            const SizedBox(height: 20),
            _buildWheelSection(foreground, accent),
          ],
          const SizedBox(height: 20),
          const SizedBox(height: 18),
          ZodiacAstronomyPanel(isLuma: isLuma),
          const SizedBox(height: 18),
          _buildScienceNote(foreground, muted, panel),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _showGuide,
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('شرح النظام والفرق بين الفلك والتنجيم'),
            style: OutlinedButton.styleFrom(
              foregroundColor: foreground,
              side: BorderSide(color: accent.withOpacity(.55)),
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWheelSection(Color foreground, Color accent) {
    return Column(
      children: [
        Center(
          child: Text('دائرة الأبراج الاثنا عشر', textDirection: TextDirection.rtl,
            style: TextStyle(color: foreground, fontSize: 19, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onScaleStart: (_) {
            _wheelStartRotation = _wheelRotation;
            _wheelStartScale = _wheelScale;
          },
          onScaleUpdate: (details) {
            setState(() {
              _wheelRotation = _wheelStartRotation + details.rotation;
              _wheelScale = (_wheelStartScale * details.scale).clamp(.82, 1.55);
            });
          },
          child: Transform.rotate(
            angle: _wheelRotation,
            child: Transform.scale(
              scale: _wheelScale,
              child: _ZodiacWheel(
                signs: _signs,
                selectedIndex: _selectedIndex,
                elementColor: _elementColor,
                onSelected: _selectSign,
                foreground: foreground,
                accent: accent,
              ),
            ),
          ),
        ),
        const SizedBox(height: 7),
        Text('اسحب بإصبعك للدوران، وبإصبعين للتكبير والتصغير.',
          textDirection: TextDirection.rtl,
          style: TextStyle(color: foreground.withOpacity(.58), fontSize: 10)),
      ],
    );
  }

  Widget _buildIntroCard(Color panel, Color foreground, Color muted, Color accent, bool isLuma) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withOpacity(.34)),
        gradient: isLuma ? const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF1A3150), Color(0xFF14243A)],
        ) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.public_rounded, color: accent, size: 25),
              const SizedBox(width: 9),
              Expanded(child: Text('أطلس الرموز الفلكية', textDirection: TextDirection.rtl,
                style: TextStyle(color: foreground, fontSize: 18, fontWeight: FontWeight.bold))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(color: accent.withOpacity(.14), borderRadius: BorderRadius.circular(20)),
                child: Text('12 رمزاً', style: TextStyle(color: foreground, fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('استكشف ترتيب الأبراج ورموزها وعناصرها وأنماطها في التقسيم الاستوائي الشائع.',
            textDirection: TextDirection.rtl, style: TextStyle(color: muted, height: 1.55, fontSize: 13)),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.info_outline_rounded, color: accent, size: 16),
              const SizedBox(width: 7),
              Expanded(child: Text('محتوى تاريخي ورمزي، وليس أداة علمية لتحليل الشخصية أو التنبؤ.',
                textDirection: TextDirection.rtl, style: TextStyle(color: foreground, fontSize: 11, height: 1.45))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildElementLegend(Color foreground, Color muted, Color panel) {
    const elements = <String>['النار', 'التراب', 'الهواء', 'الماء'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: muted.withOpacity(.15))),
      child: Wrap(
        alignment: WrapAlignment.spaceAround,
        runSpacing: 10,
        children: elements.map((element) {
          final color = _elementColor(element);
          return SizedBox(
            width: 68,
            child: Column(
              children: [
                Container(width: 12, height: 12,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: color.withOpacity(.32), blurRadius: 9)])),
                const SizedBox(height: 6),
                Text(element, style: TextStyle(color: foreground, fontSize: 11)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSelectedDetails(Color foreground, Color muted, Color panel, Color accent) {
    final sign = _selectedSign;
    final color = _elementColor(sign.element);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      child: Container(
        key: ValueKey<String>(sign.name),
        width: double.infinity,
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(.55))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 54, height: 54, alignment: Alignment.center,
                  decoration: BoxDecoration(color: color.withOpacity(.14), shape: BoxShape.circle,
                    border: Border.all(color: color.withOpacity(.55))),
                  child: Text(sign.symbol, style: TextStyle(color: color, fontSize: 32)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(sign.name, textDirection: TextDirection.rtl,
                        style: TextStyle(color: foreground, fontSize: 21, fontWeight: FontWeight.bold)),
                      Text(sign.range, textDirection: TextDirection.rtl,
                        style: TextStyle(color: muted, fontSize: 12)),
                    ],
                  ),
                ),
                Icon(Icons.touch_app_outlined, color: accent, size: 20),
              ],
            ),
            const SizedBox(height: 15),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _detailPill('العنصر', sign.element, color, foreground),
                _detailPill('النمط', sign.modality, accent, foreground),
              ],
            ),
            const SizedBox(height: 12),
            Text(sign.season, textDirection: TextDirection.rtl,
              style: TextStyle(color: muted, height: 1.5, fontSize: 12)),
            const SizedBox(height: 8),
            Text('هذا توصيف لموضع الرمز في التقسيم التنجيمي الاستوائي، ولا يصف صفات مواليد هذا البرج.',
              textDirection: TextDirection.rtl,
              style: TextStyle(color: foreground.withOpacity(.78), height: 1.5, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _detailPill(String label, String value, Color color, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: color.withOpacity(.13), borderRadius: BorderRadius.circular(20)),
      child: Text('$label: $value',
        style: TextStyle(color: foreground, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildSignCard(
    _ZodiacSign sign,
    int index, {
    required bool selected,
    required Color color,
    required Color foreground,
    required Color muted,
    required Color panel,
  }) {
    return Material(
      color: panel,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _selectSign(index),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? color : muted.withOpacity(.18), width: selected ? 1.8 : 1),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [color.withOpacity(selected ? .19 : .10), panel],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(sign.symbol, style: TextStyle(color: color, fontSize: 25)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(sign.name, textDirection: TextDirection.rtl,
                    style: TextStyle(color: foreground, fontWeight: FontWeight.bold, fontSize: 15))),
                  if (selected) Icon(Icons.check_circle, color: color, size: 16),
                ],
              ),
              const Spacer(),
              Text(sign.range, textDirection: TextDirection.rtl, style: TextStyle(color: muted, fontSize: 10)),
              const SizedBox(height: 5),
              Text('${sign.element}  •  ${sign.modality}', textDirection: TextDirection.rtl,
                style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScienceNote(Color foreground, Color muted, Color panel) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF8CA8C8).withOpacity(.22))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.science_outlined, color: Color(0xFF8CC9D8), size: 19),
              const SizedBox(width: 8),
              Text('تمييز علمي مهم', textDirection: TextDirection.rtl,
                style: TextStyle(color: foreground, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          Text('علم الفلك يدرس النجوم والكواكب وحركتها وخصائصها بالأدلة والقياس. أما التنجيم فيربط مواقع الأجرام بدلالات رمزية أو تنبؤية، وهذه الروابط ليست مثبتة علمياً.',
            textDirection: TextDirection.rtl, style: TextStyle(color: muted, fontSize: 12, height: 1.6)),
        ],
      ),
    );
  }
}

class _ZodiacWheel extends StatelessWidget {
  const _ZodiacWheel({
    required this.signs,
    required this.selectedIndex,
    required this.elementColor,
    required this.onSelected,
    required this.foreground,
    required this.accent,
  });

  final List<_ZodiacSign> signs;
  final int selectedIndex;
  final Color Function(String) elementColor;
  final ValueChanged<int> onSelected;
  final Color foreground;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 286,
      height: 286,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final center = Offset(constraints.maxWidth / 2, constraints.maxHeight / 2);
          final radius = constraints.maxWidth * .39;
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _ZodiacWheelPainter(
                  accent: accent,
                  selectedColor: elementColor(signs[selectedIndex].element),
                  selectedIndex: selectedIndex,
                )),
              ),
              Positioned(
                left: center.dx - 48,
                top: center.dy - 34,
                width: 96,
                height: 68,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.public_rounded, color: accent, size: 24),
                    const SizedBox(height: 3),
                    Text('البروج', style: TextStyle(color: foreground, fontSize: 13, fontWeight: FontWeight.bold)),
                    Text('12 قطاعاً', style: TextStyle(color: foreground.withOpacity(.55), fontSize: 9)),
                  ],
                ),
              ),
              ...List<Widget>.generate(signs.length, (index) {
                final angle = -math.pi / 2 + index * math.pi / 6;
                final point = center + Offset(math.cos(angle), math.sin(angle)) * radius;
                final selected = index == selectedIndex;
                final color = elementColor(signs[index].element);
                return Positioned(
                  left: point.dx - 19,
                  top: point.dy - 19,
                  width: 38,
                  height: 38,
                  child: Semantics(
                    button: true,
                    selected: selected,
                    label: 'برج ${signs[index].name}',
                    child: Material(
                      color: selected ? color.withOpacity(.25) : const Color(0xFF14243A),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => onSelected(index),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(shape: BoxShape.circle,
                            border: Border.all(color: selected ? color : color.withOpacity(.42), width: selected ? 2 : 1)),
                          child: Text(signs[index].symbol,
                            style: TextStyle(color: color, fontSize: selected ? 22 : 19, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

class _ZodiacWheelPainter extends CustomPainter {
  const _ZodiacWheelPainter({
    required this.accent,
    required this.selectedColor,
    required this.selectedIndex,
  });

  final Color accent;
  final Color selectedColor;
  final int selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * .39;
    final outer = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..color = accent.withOpacity(.46);
    final inner = Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = accent.withOpacity(.18);
    canvas.drawCircle(center, radius + 23, outer);
    canvas.drawCircle(center, radius - 23, inner);
    canvas.drawCircle(center, radius + 28,
      Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = selectedColor.withOpacity(.12));
    for (var i = 0; i < 12; i++) {
      final angle = -math.pi / 2 + i * math.pi / 6;
      final start = center + Offset(math.cos(angle), math.sin(angle)) * (radius - 23);
      final end = center + Offset(math.cos(angle), math.sin(angle)) * (radius + 23);
      canvas.drawLine(start, end, inner);
      if (i == selectedIndex) {
        final marker = center + Offset(math.cos(angle), math.sin(angle)) * (radius + 28);
        canvas.drawCircle(marker, 4.5, Paint()..color = selectedColor);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ZodiacWheelPainter oldDelegate) =>
      oldDelegate.accent != accent ||
      oldDelegate.selectedColor != selectedColor ||
      oldDelegate.selectedIndex != selectedIndex;
}

class _ZodiacSign {
  const _ZodiacSign({
    required this.name,
    required this.symbol,
    required this.element,
    required this.modality,
    required this.range,
    required this.season,
  });

  final String name;
  final String symbol;
  final String element;
  final String modality;
  final String range;
  final String season;
}
