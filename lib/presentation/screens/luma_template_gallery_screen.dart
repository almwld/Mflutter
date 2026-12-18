import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lottie/lottie.dart';

import '../experience/luma_template_catalog.dart';
import '../experience/luma_screen_experience.dart';

/// Lets users choose one of the 60 reusable experience presets for each
/// existing screen. The original screen and its domain state remain untouched.
class LumaTemplateGalleryScreen extends StatelessWidget {
  const LumaTemplateGalleryScreen({super.key});

  static const _sectionOrder = <String>[
    'الفلك',
    'الأبراج',
    'العناصر',
    'الجُمّل',
    'الحروف',
    'الأعداد',
    'المعرفة',
    'الأسماء الحسنى',
    'البصيرة',
    'العلوم',
    'الرفيق الإسلامي',
    'القرآن والتدبر',
    'المحادثة',
    'الوكلاء',
    'الذكاء الاصطناعي',
    'النواة',
    'مركز التحكم',
    'التدريب',
    'المجتمع',
    'التحديات',
    'الإنجازات',
    'المفضلة',
    'الملف الشخصي',
    'الإحصاءات',
    'التخصيص',
    'الإعدادات',
    'البحث',
    'الأدوات',
    'أدوات الجهاز',
    'الفيديو',
    'الدعم',
  ];

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<LumaTemplateDefinition>>{};
    for (final template in LumaTemplateCatalog.all) {
      grouped.putIfAbsent(template.section, () => <LumaTemplateDefinition>[])
          .add(template);
    }
    final sections = grouped.keys.toList()
      ..sort((a, b) {
        final ai = _sectionOrder.indexOf(a);
        final bi = _sectionOrder.indexOf(b);
        if (ai == -1 && bi == -1) return a.compareTo(b);
        if (ai == -1) return 1;
        if (bi == -1) return -1;
        return ai.compareTo(bi);
      });

    return LumaScreenExperience(
      screenId: 'luma_template_gallery_screen',
      lumaContentBuilder: (context) => Consumer<LumaController>(
        builder: (context, controller, _) => ListView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
          children: [
            _GalleryIntro(
              selectedCount: _selectedCount(controller),
              quality: controller.quality,
              onQualityChanged: controller.setQuality,
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('تم'),
              ),
            ),
            const SizedBox(height: 18),
            for (final section in sections) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 9),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        section,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '${grouped[section]!.length} قوالب',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: grouped[section]!.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 190,
                ),
                itemBuilder: (context, index) {
                  final template = grouped[section]![index];
                  final screenId = _screenId(template);
                  final selected = controller.templateForScreen(screenId) == template.id;
                  return _TemplateCard(
                    template: template,
                    selected: selected,
                    onTap: () => controller.selectTemplateForScreen(
                      screenId: screenId,
                      templateId: template.id,
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
      child: Scaffold(
      appBar: AppBar(
        title: const Text('قوالب LUMA · 60'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('تم'),
          ),
        ],
      ),
      body: Consumer<LumaController>(
        builder: (context, controller, _) => ListView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
          children: [
            _GalleryIntro(
              selectedCount: _selectedCount(controller),
              quality: controller.quality,
              onQualityChanged: controller.setQuality,
            ),
            const SizedBox(height: 18),
            for (final section in sections) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 9),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        section,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    Text(
                      '${grouped[section]!.length} قوالب',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: grouped[section]!.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 190,
                ),
                itemBuilder: (context, index) {
                  final template = grouped[section]![index];
                  final screenId = _screenId(template);
                  final selected =
                      controller.templateForScreen(screenId) == template.id;
                  return _TemplateCard(
                    template: template,
                    selected: selected,
                    onTap: () => controller.selectTemplateForScreen(
                      screenId: screenId,
                      templateId: template.id,
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
      ),
    );
  }

  int _selectedCount(LumaController controller) {
    return LumaTemplateCatalog.all.where((template) {
      return controller.templateForScreen(_screenId(template)) == template.id;
    }).length;
  }

  String _screenId(LumaTemplateDefinition template) =>
      LumaTemplateCatalog.screenIdForPath(template.screenPath);
}

class _GalleryIntro extends StatelessWidget {
  const _GalleryIntro({
    required this.selectedCount,
    required this.quality,
    required this.onQualityChanged,
  });

  final int selectedCount;
  final LumaQualityTier quality;
  final ValueChanged<LumaQualityTier> onQualityChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'مظهر مستقل لكل شاشة',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'اختر قالباً للفلك أو الأبراج أو الجُمّل أو المعرفة أو أدوات الذكاء الاصطناعي. يتغير نمط التجربة للشاشة المختارة دون استبدال محتواها أو تغيير وظائفها.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5),
          ),
          const SizedBox(height: 10),
          Text(
            '$selectedCount تعييناً نشطاً عبر الشاشات الحالية',
            style: TextStyle(
              color: colors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(child: Text('جودة الحركة')),
              DropdownButton<LumaQualityTier>(
                value: quality,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(
                    value: LumaQualityTier.high,
                    child: Text('مرتفعة'),
                  ),
                  DropdownMenuItem(
                    value: LumaQualityTier.balanced,
                    child: Text('متوازنة'),
                  ),
                  DropdownMenuItem(
                    value: LumaQualityTier.low,
                    child: Text('منخفضة'),
                  ),
                  DropdownMenuItem(
                    value: LumaQualityTier.powerSave,
                    child: Text('توفير الطاقة'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) onQualityChanged(value);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.template,
    required this.selected,
    required this.onTap,
  });

  final LumaTemplateDefinition template;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = selected ? colors.primary : colors.secondary;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 1.8 : 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 88,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: _TemplateGlyphPainter(
                        physics: template.physics,
                        accent: accent,
                        seed: template.id.hashCode,
                      ),
                    ),
                    if (template.assetPath != null)
                      IgnorePointer(
                        child: Opacity(
                          opacity: .78,
                          child: Lottie.asset(
                            template.assetPath!,
                            fit: BoxFit.contain,
                            repeat: true,
                            animate: selected,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      template.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'حركة فعلية: ${_rendererLabel(template.motionRenderer)} · ${_interactionLabel(template.interaction)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      template.assetImported
                          ? 'ملف Lottie مضمّن'
                          : 'أصل الحركة غير مستورد · يعمل تأثير Flutter المتاح',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: template.assetImported
                                ? colors.primary
                                : colors.onSurfaceVariant,
                            fontSize: 9,
                          ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(
                          selected ? Icons.check_circle : Icons.circle_outlined,
                          size: 15,
                          color: selected ? colors.primary : colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            selected ? 'القالب الحالي' : 'اختيار للشاشة',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: selected ? colors.primary : colors.onSurfaceVariant,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _rendererLabel(LumaRenderer renderer) => switch (renderer) {
        LumaRenderer.rive => 'Rive',
        LumaRenderer.lottie => 'Lottie',
        LumaRenderer.lumaGl => 'GPU',
        LumaRenderer.flutter => 'Flutter',
      };

  String _interactionLabel(LumaInteractionProfile interaction) => switch (interaction) {
        LumaInteractionProfile.tapReveal => 'كشف بالنقر',
        LumaInteractionProfile.longPressPin => 'تثبيت مطوّل',
        LumaInteractionProfile.dragExplore => 'استكشاف بالسحب',
        LumaInteractionProfile.orbitSelect => 'اختيار مداري',
        LumaInteractionProfile.letterCalculate => 'حساب الحروف',
        LumaInteractionProfile.knowledgeExpand => 'توسيع المعرفة',
        LumaInteractionProfile.rippleOnTouch => 'تموّج باللمس',
        LumaInteractionProfile.commandActivate => 'تفعيل الأوامر',
        LumaInteractionProfile.conversation => 'محادثة',
        LumaInteractionProfile.adaptiveCards => 'بطاقات تفاعلية',
      };
}

class _TemplateGlyphPainter extends CustomPainter {
  const _TemplateGlyphPainter({
    required this.physics,
    required this.accent,
    required this.seed,
  });

  final LumaPhysicsProfile physics;
  final Color accent;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withOpacity(.20),
            const Color(0xFF071326),
            const Color(0xFF030712),
          ],
        ).createShader(bounds),
    );

    final center = Offset(size.width / 2, size.height / 2);
    final line = Paint()
      ..color = accent.withOpacity(.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    final node = Paint()..color = accent.withOpacity(.9);

    switch (physics) {
      case LumaPhysicsProfile.particles:
        for (var i = 0; i < 34; i++) {
          final x = ((i * 37 + seed.abs() % 97) % 101) / 101 * size.width;
          final y = ((i * 53 + seed.abs() % 71) % 97) / 97 * size.height;
          final radius = 1.1 + (i % 4) * .45;
          canvas.drawCircle(Offset(x, y), radius, node);
        }
        break;
      case LumaPhysicsProfile.orbital:
        for (var i = 0; i < 3; i++) {
          final rect = Rect.fromCenter(
            center: center,
            width: 38.0 + i * 28,
            height: 20.0 + i * 19,
          );
          canvas.drawOval(rect, line);
          final angle = (seed % 17) * .13 + i * 2.1;
          final planet = Offset(
            center.dx + math.cos(angle) * rect.width / 2,
            center.dy + math.sin(angle) * rect.height / 2,
          );
          canvas.drawCircle(planet, 3.2 + i * .5, node);
        }
        canvas.drawCircle(center, 6, node);
        break;
      case LumaPhysicsProfile.fluid:
        for (var i = 0; i < 4; i++) {
          final path = Path()..moveTo(0, size.height * (.28 + i * .16));
          for (var x = 0.0; x <= size.width; x += 4) {
            final y = size.height * (.28 + i * .16) +
                math.sin(x / 18 + i * .9 + seed % 9) * (5 + i * 1.5);
            path.lineTo(x, y);
          }
          canvas.drawPath(path, line);
        }
        break;
      case LumaPhysicsProfile.knowledgeGraph:
        final nodes = List.generate(9, (i) {
          final angle = (i / 9) * math.pi * 2 + (seed % 11) * .1;
          return Offset(
            center.dx + math.cos(angle) * size.width * .34,
            center.dy + math.sin(angle) * size.height * .34,
          );
        });
        for (var i = 0; i < nodes.length; i++) {
          canvas.drawLine(nodes[i], nodes[(i + 2) % nodes.length], line);
          canvas.drawLine(nodes[i], center, line..color = accent.withOpacity(.2));
          canvas.drawCircle(nodes[i], 3, node);
        }
        canvas.drawCircle(center, 5, node);
        break;
      case LumaPhysicsProfile.none:
        canvas.drawCircle(center, 28, line);
        canvas.drawCircle(center, 17, line);
        canvas.drawCircle(center, 6, node);
        for (var i = 0; i < 8; i++) {
          final angle = i / 8 * math.pi * 2;
          canvas.drawCircle(
            Offset(center.dx + math.cos(angle) * 37, center.dy + math.sin(angle) * 28),
            2.2,
            node,
          );
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _TemplateGlyphPainter oldDelegate) =>
      oldDelegate.physics != physics ||
      oldDelegate.accent != accent ||
      oldDelegate.seed != seed;
}
