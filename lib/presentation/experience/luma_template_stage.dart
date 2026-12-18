import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import 'luma_gpu_scene_view.dart';

import 'luma_template_catalog.dart';

/// Full-canvas LUMA presentation. The opaque scene replaces the fixed route
/// surface; a screen may supply a data-driven content widget in [content].
class LumaTemplateStage extends StatefulWidget {
  const LumaTemplateStage({
    required this.template,
    required this.quality,
    this.content,
    super.key,
  });

  final LumaTemplateDefinition template;
  final LumaQualityTier quality;
  final Widget? content;

  @override
  State<LumaTemplateStage> createState() => _LumaTemplateStageState();
}

class _LumaTemplateStageState extends State<LumaTemplateStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  Offset _parallax = Offset.zero;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: _motionDurationFor(widget.quality),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.of(context).disableAnimations ||
        widget.quality == LumaQualityTier.powerSave;
    if (reduceMotion) {
      _motion.stop();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant LumaTemplateStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quality != widget.quality) {
      _motion.duration = _motionDurationFor(widget.quality);
      final reducedMotion = MediaQuery.of(context).disableAnimations ||
          widget.quality == LumaQualityTier.powerSave;
      if (reducedMotion) {
        _motion.stop();
      } else {
        _motion.repeat();
      }
    }
  }

  Duration _motionDurationFor(LumaQualityTier quality) => switch (quality) {
        LumaQualityTier.high => const Duration(seconds: 18),
        LumaQualityTier.balanced => const Duration(seconds: 24),
        LumaQualityTier.low => const Duration(seconds: 38),
        LumaQualityTier.powerSave => const Duration(seconds: 60),
      };

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.of(context).disableAnimations ||
        widget.quality == LumaQualityTier.powerSave;
    final palette = _LumaCosmicPalette.forTemplate(widget.template);
    final accent = palette.accent;
    final titleStyle = Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: const Color(0xFFF4F6FF),
          fontWeight: FontWeight.w700,
          letterSpacing: .2,
        );

    return ColoredBox(
      color: const Color(0xFF050914),
      child: Listener(
        onPointerMove: (event) {
          final viewport = MediaQuery.sizeOf(context);
          if (viewport.width <= 0 || viewport.height <= 0) return;
          final next = Offset(
            ((event.localPosition.dx / viewport.width) - .5) * 2,
            ((event.localPosition.dy / viewport.height) - .5) * 2,
          );
          if ((next - _parallax).distance > .025) {
            setState(() => _parallax = next);
          }
        },
        onPointerUp: (_) => setState(() => _parallax = Offset.zero),
        onPointerCancel: (_) => setState(() => _parallax = Offset.zero),
        child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -.28),
                radius: 1.15,
                colors: [
                  palette.nebula.withOpacity(.58),
                  palette.deep,
                  const Color(0xFF030611),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _motion,
                builder: (context, _) => CustomPaint(
                  painter: _LumaNetworkPainter(
                    progress: reducedMotion ? 0 : _motion.value,
                    accent: accent,
                    palette: palette,
                    density: switch (widget.quality) {
                      LumaQualityTier.high => 28,
                      LumaQualityTier.balanced => 18,
                      LumaQualityTier.low => 10,
                      LumaQualityTier.powerSave => 6,
                    },
                    profile: widget.template.physics,
                    parallax: _parallax,
                  ),
                ),
              ),
            ),
          ),
          if (widget.template.renderer == LumaRenderer.lumaGl)
            Positioned.fill(
              child: IgnorePointer(
                child: LumaGpuSceneView(
                  sceneId: switch (widget.template.physics) {
                    LumaPhysicsProfile.knowledgeGraph => 'knowledge-network',
                    LumaPhysicsProfile.fluid => 'liquid-surface',
                    _ => 'particle-space',
                  },
                  quality: widget.quality,
                  enabled: !reducedMotion,
                  fallback: widget.template.assetPath == null
                      ? const SizedBox.expand()
                      : Lottie.asset(
                          widget.template.assetPath!,
                          fit: BoxFit.cover,
                          repeat: true,
                          animate: !reducedMotion,
                        ),
                ),
              ),
            )
          else if (widget.template.assetPath != null)
            Center(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: Opacity(
                    opacity: .94,
                    child: Lottie.asset(
                      widget.template.assetPath!,
                      fit: BoxFit.contain,
                      repeat: true,
                      animate: !reducedMotion,
                    ),
                  ),
                ),
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(flex: 2),
                  Text(
                    widget.template.section.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: accent.withOpacity(.9),
                          letterSpacing: 3.2,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.template.title,
                    textAlign: TextAlign.center,
                    style: titleStyle,
                  ),
                  if (widget.content != null) ...[
                    const SizedBox(height: 28),
                    Expanded(
                      flex: 3,
                      child: Center(
                        child: Theme(
                          data: Theme.of(context).copyWith(
                            brightness: Brightness.dark,
                            scaffoldBackgroundColor: Colors.transparent,
                            colorScheme: Theme.of(context).colorScheme.copyWith(
                                  brightness: Brightness.dark,
                                  surface: const Color(0xCC101D31),
                                  onSurface: const Color(0xFFF4F6FF),
                                ),
                          ),
                          child: widget.content!,
                        ),
                      ),
                    ),
                  ] else
                    const Spacer(flex: 3),
                  Text(
                    'L U M A',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white.withOpacity(.48),
                          letterSpacing: 7,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }
}

class _LumaCosmicPalette {
  const _LumaCosmicPalette({
    required this.deep,
    required this.nebula,
    required this.secondary,
    required this.accent,
  });
  final Color deep;
  final Color nebula;
  final Color secondary;
  final Color accent;

  static _LumaCosmicPalette forTemplate(LumaTemplateDefinition template) {
    final section = template.section;
    if (section == 'الفلك' || section == 'أدوات الجهاز') {
      return const _LumaCosmicPalette(deep: Color(0xFF07132D), nebula: Color(0xFF4356C8), secondary: Color(0xFF35C8E8), accent: Color(0xFF9CCBFF));
    }
    if (section == 'الأبراج') {
      return const _LumaCosmicPalette(deep: Color(0xFF180D2B), nebula: Color(0xFF8148C7), secondary: Color(0xFFFF77C8), accent: Color(0xFFD8B7FF));
    }
    if (section == 'العناصر') {
      return const _LumaCosmicPalette(deep: Color(0xFF101A2C), nebula: Color(0xFFB45A32), secondary: Color(0xFF31C6C2), accent: Color(0xFFFFC27A));
    }
    if (section == 'الجُمّل' || section == 'الحروف') {
      return const _LumaCosmicPalette(deep: Color(0xFF171126), nebula: Color(0xFF7650B8), secondary: Color(0xFFE0A86B), accent: Color(0xFFC8B5FF));
    }
    if (section == 'الأعداد' || section == 'المعرفة' || section == 'العلوم') {
      return const _LumaCosmicPalette(deep: Color(0xFF071A2A), nebula: Color(0xFF176B9A), secondary: Color(0xFF5CD6D0), accent: Color(0xFF8DDCFF));
    }
    if (section == 'الأسماء الحسنى' || section == 'القرآن والتدبر' || section == 'الرفيق الإسلامي') {
      return const _LumaCosmicPalette(deep: Color(0xFF0B1B1B), nebula: Color(0xFF286B60), secondary: Color(0xFFC6A66A), accent: Color(0xFF9EDBC8));
    }
    if (section == 'المحادثة' || section == 'الذكاء الاصطناعي' || section == 'النواة' || section == 'الوكلاء') {
      return const _LumaCosmicPalette(deep: Color(0xFF081329), nebula: Color(0xFF3656A8), secondary: Color(0xFF43D7E8), accent: Color(0xFFB2C8FF));
    }
    if (section == 'المجتمع' || section == 'الإنجازات' || section == 'التحديات') {
      return const _LumaCosmicPalette(deep: Color(0xFF1B1026), nebula: Color(0xFF854A9D), secondary: Color(0xFFFF8EAA), accent: Color(0xFFE8B8FF));
    }
    return const _LumaCosmicPalette(deep: Color(0xFF10172A), nebula: Color(0xFF3E5790), secondary: Color(0xFF6FC9D8), accent: Color(0xFFB8D5FF));
  }
}

class _LumaNetworkPainter extends CustomPainter {
  const _LumaNetworkPainter({
    required this.progress,
    required this.accent,
    required this.palette,
    required this.density,
    required this.profile,
    required this.parallax,
  });

  final double progress;
  final Color accent;
  final _LumaCosmicPalette palette;
  final int density;
  final LumaPhysicsProfile profile;
  final Offset parallax;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final nebulaPaint = Paint()
      ..shader = RadialGradient(
        colors: [palette.nebula.withOpacity(.24), palette.secondary.withOpacity(.10), Colors.transparent],
        stops: const [0, .42, 1],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * (.22 + parallax.dx * .025), size.height * (.34 + parallax.dy * .025)),
        radius: size.shortestSide * .72,
      ));
    canvas.drawRect(Offset.zero & size, nebulaPaint);
    final secondNebula = Paint()
      ..shader = RadialGradient(
        colors: [palette.secondary.withOpacity(.13), Colors.transparent],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * .82, size.height * .68),
        radius: size.shortestSide * .56,
      ));
    canvas.drawRect(Offset.zero & size, secondNebula);

    final dustPaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < density * 9; i++) {
      final seed = i * 12.9898;
      final x = ((math.sin(seed * 78.233) * 43758.5453).abs() % 1).toDouble();
      final y = ((math.sin(seed * 39.425 + 17) * 24634.6345).abs() % 1).toDouble();
      final twinkle = .35 + .65 * (.5 + .5 * math.sin(progress * math.pi * 2 + i * .91));
      dustPaint.color = (i % 7 == 0 ? palette.secondary : Colors.white).withOpacity(.12 + twinkle * .38);
      final drift = math.sin(progress * math.pi * 2 + i * .37) * (2 + i % 5);
      canvas.drawCircle(Offset(x * size.width + parallax.dx * 9, (y * size.height + drift) % size.height + parallax.dy * 9), i % 11 == 0 ? 1.25 : .55 + twinkle * .45, dustPaint);
    }

    final points = <Offset>[];
    for (var i = 0; i < density; i++) {
      final column = i % 5;
      final row = i ~/ 5;
      final phase = progress * math.pi * 2 + i * .73;
      points.add(Offset(
        size.width * (.10 + column * .20) +
            math.sin(phase) * size.width * .018 + parallax.dx * 13,
        size.height * (.20 + row * .19) +
            math.cos(phase * .83) * size.height * .025 + parallax.dy * 13,
      ));
    }

    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = accent.withOpacity(.16);
    for (var i = 0; i < points.length; i++) {
      for (var j = i + 1; j < points.length; j++) {
        if ((points[i] - points[j]).distance < size.width * .27) {
          canvas.drawLine(points[i], points[j], linePaint);
        }
      }
    }

    final nodePaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < points.length; i++) {
      final pulse = .5 + .5 * math.sin(progress * math.pi * 2 + i);
      nodePaint.color = accent.withOpacity(.30 + pulse * .48);
      canvas.drawCircle(points[i], 1.2 + pulse * 1.8, nodePaint);
      if (i % 5 == 0) {
        final sparkle = Paint()..color = palette.secondary.withOpacity(.12 + pulse * .20)..strokeWidth = .65;
        canvas.drawLine(points[i] + const Offset(-4, 0), points[i] + const Offset(4, 0), sparkle);
        canvas.drawLine(points[i] + const Offset(0, -4), points[i] + const Offset(0, 4), sparkle);
      }
    }

    final horizon = Paint()
      ..color = accent.withOpacity(.08)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height * .52),
      Offset(size.width, size.height * .52),
      horizon,
    );

    if (profile == LumaPhysicsProfile.orbital) {
      final orbitPaint = Paint()
        ..color = accent.withOpacity(.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      final center = Offset(size.width * .5, size.height * .49);
      for (var i = 1; i <= 3; i++) {
        final rect = Rect.fromCenter(
          center: center,
          width: size.width * (.20 + i * .18),
          height: size.height * (.10 + i * .13),
        );
        canvas.drawOval(rect, orbitPaint);
        final angle = progress * math.pi * 2 * (i.isEven ? -1 : 1) + i;
        final planet = center +
            Offset(math.cos(angle) * rect.width * .5,
                math.sin(angle) * rect.height * .5);
        canvas.drawCircle(
          planet,
          2.4 + i * .7,
          Paint()..color = accent.withOpacity(.8),
        );
      }
    } else if (profile == LumaPhysicsProfile.knowledgeGraph) {
      final constellationPaint = Paint()
        ..color = palette.secondary.withOpacity(.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8;
      final center = Offset(size.width * .5, size.height * .48);
      for (var ring = 0; ring < 3; ring++) {
        final rect = Rect.fromCenter(
          center: center,
          width: size.width * (.24 + ring * .20),
          height: size.height * (.12 + ring * .12),
        );
        canvas.drawArc(rect, progress * math.pi * 2 + ring, math.pi * 1.35,
            false, constellationPaint);
        final angle = progress * math.pi * 2 * (ring.isEven ? 1 : -1) + ring * 1.7;
        final node = center + Offset(math.cos(angle) * rect.width * .5,
            math.sin(angle) * rect.height * .5);
        canvas.drawCircle(node, 2.2 + ring * .6,
            Paint()..color = palette.accent.withOpacity(.82));
      }
    } else if (profile == LumaPhysicsProfile.fluid) {
      for (var band = 0; band < 4; band++) {
        final path = Path();
        final baseY = size.height * (.36 + band * .105);
        for (var x = 0.0; x <= size.width; x += 8) {
          final y = baseY +
              math.sin(x / size.width * math.pi * 3 +
                      progress * math.pi * 2 + band * .8) *
                  (7 + band * 2);
          if (x == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = accent.withOpacity(.10 + band * .025)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LumaNetworkPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accent != accent ||
      oldDelegate.palette != palette ||
      oldDelegate.density != density ||
      oldDelegate.profile != profile ||
      oldDelegate.parallax != parallax;
}
