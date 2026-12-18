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
                    templateId: widget.template.id,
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
          if (widget.content != null)
            Positioned.fill(
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 104, 12, 54),
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      brightness: Brightness.dark,
                      scaffoldBackgroundColor: Colors.transparent,
                      colorScheme: Theme.of(context).colorScheme.copyWith(
                        brightness: Brightness.dark,
                        surface: const Color(0xFF14243A),
                        onSurface: const Color(0xFFF4F6FF),
                      ),
                    ),
                    child: widget.content!,
                  ),
                ),
              ),
            ),
          Positioned(
            top: 0,
            left: 24,
            right: 24,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.template.section.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: accent.withOpacity(.9),
                        letterSpacing: 3.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.template.title,
                      textAlign: TextAlign.center,
                      style: titleStyle,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'L U M A',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.white.withOpacity(.48),
                    letterSpacing: 7,
                    fontWeight: FontWeight.w500,
                  ),
                ),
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
    required this.templateId,
    required this.parallax,
  });

  final double progress;
  final Color accent;
  final _LumaCosmicPalette palette;
  final int density;
  final LumaPhysicsProfile profile;
  final String templateId;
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

    _paintTemplateMotif(canvas, size);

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

  void _paintTemplateMotif(Canvas canvas, Size size) {
    final id = templateId;
    final center = Offset(size.width * .5, size.height * .48);
    final shortSide = size.shortestSide;
    final motifPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.15
      ..color = palette.accent.withOpacity(.20);

    // Sacred-knowledge screens use a restrained geometric rosette. It stays
    // behind the supplied source text and never draws or alters Quran content.
    if (id.startsWith('daily_verse') ||
        id.startsWith('great_verses') ||
        id.startsWith('divine_name') ||
        id.startsWith('companion_')) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      for (var ring = 0; ring < 3; ring++) {
        final radius = shortSide * (.105 + ring * .075);
        final sides = ring == 0 ? 8 : 12;
        final path = Path();
        for (var i = 0; i < sides; i++) {
          final angle = (math.pi * 2 * i / sides) +
              (ring.isEven ? 0 : math.pi / sides) +
              (ring == 2 ? math.pi / 12 : 0);
          final point = Offset(math.cos(angle) * radius,
              math.sin(angle) * radius);
          if (i == 0) {
            path.moveTo(point.dx, point.dy);
          } else {
            path.lineTo(point.dx, point.dy);
          }
        }
        path.close();
        canvas.drawPath(path, motifPaint..color = palette.secondary.withOpacity(.10 + ring * .025));
        canvas.drawCircle(Offset.zero, radius * .52,
            motifPaint..color = palette.accent.withOpacity(.10));
      }
      canvas.restore();
      return;
    }

    // Letter and Abjad scenes get measured, flowing geometric strokes rather
    // than a substitute font or generated glyphs.
    if (id.startsWith('letter_') ||
        id.startsWith('abjad_')) {
      final path = Path()
        ..moveTo(size.width * .18, size.height * .57)
        ..cubicTo(size.width * .30, size.height * .24,
            size.width * .43, size.height * .78,
            size.width * .55, size.height * .43)
        ..cubicTo(size.width * .66, size.height * .16,
            size.width * .75, size.height * .72,
            size.width * .84, size.height * .38);
      canvas.drawPath(path, motifPaint..strokeWidth = 2.0);
      for (var i = 0; i < 5; i++) {
        final x = size.width * (.22 + i * .14);
        canvas.drawCircle(Offset(x, size.height * (.32 + (i.isEven ? .08 : -.04))),
            2.0 + (i % 3), motifPaint..style = PaintingStyle.fill);
      }
      motifPaint.style = PaintingStyle.stroke;
      return;
    }

    // Voice, chat and agent flows use a responsive waveform / signal rail.
    if (id.startsWith('chat_') ||
        id.startsWith('agent_') ||
        id.startsWith('agents_') ||
        id == 'ai_model_space' ||
        id == 'nucleus_core') {
      final wave = Path();
      for (var i = 0; i <= 48; i++) {
        final x = size.width * i / 48;
        final envelope = math.sin(math.pi * i / 48).abs();
        final y = center.dy +
            math.sin(i * .72 + progress * math.pi * 2) *
                shortSide * .075 * envelope;
        if (i == 0) {
          wave.moveTo(x, y);
        } else {
          wave.lineTo(x, y);
        }
      }
      canvas.drawPath(wave, motifPaint..color = palette.secondary.withOpacity(.24)..strokeWidth = 1.8);
      for (var i = 0; i < 7; i++) {
        final x = size.width * (.16 + i * .113);
        final pulse = .5 + .5 * math.sin(progress * math.pi * 2 + i * .8);
        canvas.drawCircle(Offset(x, center.dy), 2 + pulse * 3,
            Paint()..color = palette.accent.withOpacity(.20 + pulse * .28));
      }
      return;
    }

    // Elemental screens layer four distinct streams, not one generic liquid.
    if (id == 'four_elements' || id == 'elemental_flow') {
      const colors = [
        Color(0xFFFFA45B),
        Color(0xFF45C9F0),
        Color(0xFF9AD6A0),
        Color(0xFFE5D0A2),
      ];
      for (var band = 0; band < colors.length; band++) {
        final path = Path();
        final baseY = size.height * (.34 + band * .105);
        for (var step = 0; step <= 40; step++) {
          final x = size.width * step / 40;
          final y = baseY +
              math.sin(step * .24 + progress * math.pi * 2 + band * 1.35) *
                  (5 + band * 2.2);
          if (step == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        canvas.drawPath(path, Paint()
          ..color = colors[band].withOpacity(.26)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6);
      }
      return;
    }

    // Numerical and comparison views use concentric measurement rings.
    if (id.startsWith('number_') ||
        id == 'comparison_links' ||
        id == 'statistics_dashboard') {
      for (var ring = 0; ring < 5; ring++) {
        final radius = shortSide * (.09 + ring * .055);
        final rect = Rect.fromCircle(center: center, radius: radius);
        final start = progress * math.pi * 2 * (ring.isEven ? 1 : -1) + ring;
        canvas.drawArc(rect, start, math.pi * (1.12 + ring * .08), false,
            motifPaint..color = palette.secondary.withOpacity(.10 + ring * .025));
        final marker = center + Offset(math.cos(start) * radius,
            math.sin(start) * radius);
        canvas.drawCircle(marker, 2.0 + ring * .35,
            Paint()..color = palette.accent.withOpacity(.52));
      }
      return;
    }

    // Community and achievement scenes receive a gentle ascending trajectory.
    if (id.startsWith('community_') ||
        id.startsWith('challenge_') ||
        id == 'leaderboard_ranks') {
      final path = Path()
        ..moveTo(size.width * .12, size.height * .72)
        ..cubicTo(size.width * .34, size.height * .62,
            size.width * .43, size.height * .40,
            size.width * .58, size.height * .48)
        ..cubicTo(size.width * .72, size.height * .56,
            size.width * .78, size.height * .27,
            size.width * .90, size.height * .22);
      canvas.drawPath(path, motifPaint..color = palette.accent.withOpacity(.22)..strokeWidth = 1.8);
      for (var i = 0; i < 6; i++) {
        final x = size.width * (.16 + i * .135);
        final y = size.height * (.69 - i * .085);
        canvas.drawCircle(Offset(x, y), 2.2 + (i % 2),
            Paint()..color = palette.secondary.withOpacity(.42));
      }
      return;
    }

    // The video studio is composed as an editorial timeline with a moving
    // playhead, clip lanes and timing marks.
    if (id == 'video_studio_timeline') {
      for (var lane = 0; lane < 4; lane++) {
        final y = size.height * (.38 + lane * .095);
        final left = size.width * (.14 + (lane.isEven ? .02 : .12));
        final right = size.width * (.86 - (lane.isEven ? .10 : .02));
        final rect = Rect.fromLTRB(left, y, right, y + 12);
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(5)),
            Paint()..color = palette.secondary.withOpacity(.12 + lane * .025));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(left, y, left + (right - left) * (.34 + lane * .12), y + 12),
            const Radius.circular(5)),
          Paint()..color = palette.accent.withOpacity(.24));
      }
      final playheadX = size.width * (.18 + .64 * progress);
      canvas.drawLine(Offset(playheadX, size.height * .32),
          Offset(playheadX, size.height * .78),
          Paint()..color = palette.accent.withOpacity(.78)..strokeWidth = 1.5);
      return;
    }

    // Settings, profile, favorites and personalization screens use an orderly
    // control-panel rhythm, leaving real controls to the supplied content.
    if (id == 'settings_controls' ||
        id == 'personalization_controls' ||
        id == 'customize_palette' ||
        id == 'profile_identity' ||
        id == 'favorites_shelf' ||
        id == 'training_lab') {
      for (var row = 0; row < 4; row++) {
        final y = size.height * (.34 + row * .105);
        final rect = Rect.fromLTWH(size.width * .20, y, size.width * .60, 24);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(8)),
          Paint()..color = palette.secondary.withOpacity(.055));
        final knobX = size.width * (.34 + ((row * .17 + progress * .08) % .48));
        canvas.drawCircle(Offset(knobX, y + 12), 4,
            Paint()..color = palette.accent.withOpacity(.46));
      }
      return;
    }

    // Search, help and technology exploration use a quiet scanning aperture.
    if (id == 'advanced_search' ||
        id == 'technology_explorer' ||
        id == 'help_guide') {
      final radius = shortSide * (.16 + .012 * math.sin(progress * math.pi * 2));
      canvas.drawCircle(center, radius, motifPaint..color = palette.secondary.withOpacity(.16));
      canvas.drawCircle(center, radius * .72,
          motifPaint..color = palette.accent.withOpacity(.10));
      final angle = progress * math.pi * 2;
      final ray = center + Offset(math.cos(angle), math.sin(angle)) * radius * 1.35;
      canvas.drawLine(center, ray,
          motifPaint..color = palette.accent.withOpacity(.38)..strokeWidth = 1.5);
      return;
    }

    // Galleries, launch and hub screens receive a modular constellation grid.
    if (id == 'template_gallery' ||
        id == 'more_tools_grid' ||
        id == 'splash_transition' ||
        id == 'sovereign_hub' ||
        id == 'about_identity') {
      for (var row = 0; row < 3; row++) {
        for (var column = 0; column < 3; column++) {
          final x = size.width * (.29 + column * .21);
          final y = size.height * (.34 + row * .15);
          final phase = progress * math.pi * 2 + row * .8 + column * .65;
          final pulse = .5 + .5 * math.sin(phase);
          final rect = Rect.fromCenter(
              center: Offset(x, y), width: 22 + pulse * 5, height: 18 + pulse * 4);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(5)),
            Paint()..color = palette.secondary.withOpacity(.08 + pulse * .10));
          canvas.drawCircle(Offset(x, y), 1.8 + pulse * 1.2,
              Paint()..color = palette.accent.withOpacity(.45 + pulse * .25));
        }
      }
      return;
    }

    // Cosmic exploration scenes use a spiral star map; planet templates
    // instead use elliptical orbital tracks with independently moving bodies.
    if (id.startsWith('cosmos_')) {
      for (var arm = 0; arm < 3; arm++) {
        final path = Path();
        for (var step = 0; step <= 42; step++) {
          final t = step / 42;
          final angle = t * math.pi * 2.8 + arm * math.pi * 2 / 3 +
              progress * math.pi * .35;
          final radius = shortSide * (.035 + t * .27);
          final point = center + Offset(math.cos(angle), math.sin(angle)) * radius;
          if (step == 0) {
            path.moveTo(point.dx, point.dy);
          } else {
            path.lineTo(point.dx, point.dy);
          }
        }
        canvas.drawPath(path, motifPaint..color = palette.secondary.withOpacity(.12 + arm * .025));
      }
      return;
    }
    if (id == 'planet_orbits') {
      final sunRadius = shortSide * .026;
      canvas.drawCircle(center, sunRadius * 2.7,
          Paint()..color = const Color(0xFFFFC66D).withOpacity(.10));
      canvas.drawCircle(center, sunRadius,
          Paint()..color = const Color(0xFFFFD27A).withOpacity(.88));
      for (var orbit = 0; orbit < 8; orbit++) {
        final rx = shortSide * (.085 + orbit * .043);
        final ry = rx * (.48 + orbit * .018);
        final rect = Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);
        canvas.drawOval(rect,
            motifPaint..color = palette.secondary.withOpacity(.11 + orbit * .009));
        final angle = progress * math.pi * 2 * (1.0 / (1 + orbit * .72)) +
            orbit * .83;
        final body = Offset(center.dx + math.cos(angle) * rx,
            center.dy + math.sin(angle) * ry);
        final bodyColor = Color.lerp(palette.accent, palette.secondary,
            orbit / 7)!;
        canvas.drawCircle(body, 2.2 + (7 - orbit) * .22,
            Paint()..color = bodyColor.withOpacity(.88));
        canvas.drawCircle(body, 4.8 + (7 - orbit) * .28,
            Paint()..color = bodyColor.withOpacity(.10));
      }
      return;
    }

    if (id.startsWith('planet_') || id == 'cosmic_dashboard' || id == 'cosmic_cycles') {
      for (var ring = 0; ring < 4; ring++) {
        final rect = Rect.fromCenter(
          center: center,
          width: shortSide * (.30 + ring * .16),
          height: shortSide * (.12 + ring * .075),
        );
        canvas.drawOval(rect,
            motifPaint..color = palette.secondary.withOpacity(.12 + ring * .025));
        final angle = progress * math.pi * 2 * (ring.isEven ? 1 : -1) + ring * 1.4;
        final body = Offset(center.dx + math.cos(angle) * rect.width * .5,
            center.dy + math.sin(angle) * rect.height * .5);
        canvas.drawCircle(body, 2.8 + ring * .5,
            Paint()..color = palette.accent.withOpacity(.72));
      }
      return;
    }
    if (id == 'zodiac_sign_cards') {
      // Card mode gets a twelve-cell atlas motif, distinct from the orbital wheel.
      for (var row = 0; row < 4; row++) {
        for (var column = 0; column < 3; column++) {
          final index = row * 3 + column;
          final pulse = .5 + .5 * math.sin(progress * math.pi * 2 + index * .48);
          final rect = Rect.fromCenter(
            center: Offset(
              size.width * (.34 + column * .16),
              size.height * (.34 + row * .105),
            ),
            width: shortSide * .105,
            height: shortSide * .072,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(7)),
            Paint()..color = palette.secondary.withOpacity(.035 + pulse * .035),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(7)),
            motifPaint..color = palette.accent.withOpacity(.09 + pulse * .08),
          );
          canvas.drawCircle(
            Offset(rect.left + rect.width * .22, rect.center.dy),
            2.0 + pulse,
            Paint()..color = palette.secondary.withOpacity(.18 + pulse * .18),
          );
          canvas.drawLine(
            Offset(rect.left + rect.width * .40, rect.center.dy),
            Offset(rect.right - rect.width * .12, rect.center.dy),
            motifPaint..color = palette.accent.withOpacity(.08 + pulse * .08),
          );
        }
      }
      return;
    }
    if (id == 'zodiac_wheel') {
      final radius = shortSide * .22;
      canvas.drawCircle(center, radius, motifPaint);
      canvas.drawCircle(center, radius * .72,
          motifPaint..color = palette.secondary.withOpacity(.12));
      for (var sector = 0; sector < 12; sector++) {
        final angle = sector * math.pi / 6 + progress * math.pi / 18;
        final inner = center + Offset(math.cos(angle), math.sin(angle)) * radius * .72;
        final outer = center + Offset(math.cos(angle), math.sin(angle)) * radius;
        canvas.drawLine(inner, outer,
            motifPaint..color = palette.accent.withOpacity(.22));
        final marker = center +
            Offset(math.cos(angle), math.sin(angle)) * radius * 1.12;
        canvas.drawCircle(marker, 1.8,
            Paint()..color = palette.secondary.withOpacity(.55));
      }

      // A second, deliberately irregular star-path hints at the real ecliptic
      // constellations (including Ophiuchus) without pretending their sky
      // boundaries are twelve equal sectors.
      const radial = <double>[1.34, 1.28, 1.42, 1.31, 1.39, 1.25, 1.44,
        1.30, 1.48, 1.27, 1.40, 1.32, 1.46];
      final path = Path();
      for (var i = 0; i < radial.length; i++) {
        final angle = i * math.pi * 2 / radial.length -
            math.pi / 2 + progress * math.pi / 42;
        final point = center +
            Offset(math.cos(angle), math.sin(angle)) * radius * radial[i];
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
        final pulse = .5 + .5 * math.sin(progress * math.pi * 2 + i * .7);
        canvas.drawCircle(point, 1.7 + pulse * .9,
            Paint()..color = (i == 8 ? palette.accent : palette.secondary)
                .withOpacity(.38 + pulse * .35));
      }
      path.close();
      canvas.drawPath(path,
          motifPaint..color = palette.secondary.withOpacity(.12));
      return;
    }

    // Knowledge and insight templates form a branching, explorable graph.
    if (id.startsWith('knowledge_') ||
        id.startsWith('insight_')) {
      final nodes = <Offset>[
        center,
        Offset(size.width * .27, size.height * .35),
        Offset(size.width * .73, size.height * .34),
        Offset(size.width * .22, size.height * .68),
        Offset(size.width * .78, size.height * .66),
        Offset(size.width * .50, size.height * .22),
        Offset(size.width * .50, size.height * .76),
      ];
      final edges = <List<int>>[
        [0, 1], [0, 2], [0, 3], [0, 4], [0, 5], [0, 6], [1, 5], [2, 5], [3, 6], [4, 6],
      ];
      for (final edge in edges) {
        canvas.drawLine(nodes[edge[0]], nodes[edge[1]],
            motifPaint..color = palette.secondary.withOpacity(.18));
      }
      for (var i = 0; i < nodes.length; i++) {
        final pulse = .5 + .5 * math.sin(progress * math.pi * 2 + i * .9);
        canvas.drawCircle(nodes[i], 3 + pulse * 2,
            Paint()..color = palette.accent.withOpacity(.35 + pulse * .35));
      }
      return;
    }

    // Science and miracle explainers use a molecular / wave-field motif.
    if (id == 'miracle_explorer' || id == 'science_cards') {
      final nodes = <Offset>[
        center,
        center + Offset(-shortSide * .15, -shortSide * .08),
        center + Offset(shortSide * .15, -shortSide * .08),
        center + Offset(-shortSide * .15, shortSide * .08),
        center + Offset(shortSide * .15, shortSide * .08),
      ];
      for (var i = 1; i < nodes.length; i++) {
        canvas.drawLine(nodes[0], nodes[i],
            motifPaint..color = palette.secondary.withOpacity(.18));
      }
      for (var i = 0; i < nodes.length; i++) {
        final radius = i == 0 ? 5.0 : 3.2;
        canvas.drawCircle(nodes[i], radius,
            Paint()..color = palette.accent.withOpacity(.56));
        canvas.drawCircle(nodes[i], radius * 2.2,
            motifPaint..color = palette.secondary.withOpacity(.12));
      }
      return;
    }

    // Device, AR and gaze templates use a calibrated scanning reticle.
    if (id == 'ar_lens_space' || id == 'gaze_calibration') {
      final radius = shortSide * .18;
      canvas.drawCircle(center, radius, motifPaint);
      canvas.drawCircle(center, radius * .72,
          motifPaint..color = palette.secondary.withOpacity(.14));
      canvas.drawLine(center - Offset(radius * 1.3, 0),
          center + Offset(radius * 1.3, 0), motifPaint);
      canvas.drawLine(center - Offset(0, radius * 1.3),
          center + Offset(0, radius * 1.3), motifPaint);
      final angle = progress * math.pi * 2;
      final scan = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      canvas.drawCircle(scan, 3.2,
          Paint()..color = palette.accent.withOpacity(.72));
    }
  }

  @override
  bool shouldRepaint(covariant _LumaNetworkPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accent != accent ||
      oldDelegate.palette != palette ||
      oldDelegate.density != density ||
      oldDelegate.profile != profile ||
      oldDelegate.templateId != templateId ||
      oldDelegate.parallax != parallax;
}
