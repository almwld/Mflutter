import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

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

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant LumaTemplateStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quality != widget.quality) {
      if (widget.quality == LumaQualityTier.powerSave) {
        _motion.stop();
      } else if (!_motion.isAnimating) {
        _motion.repeat();
      }
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.of(context).disableAnimations ||
        widget.quality == LumaQualityTier.powerSave;
    final accent = Theme.of(context).colorScheme.secondary;
    final titleStyle = Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: const Color(0xFFF4F6FF),
          fontWeight: FontWeight.w700,
          letterSpacing: .2,
        );

    return ColoredBox(
      color: const Color(0xFF050914),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -.28),
                radius: 1.15,
                colors: [
                  Color(0xFF172B48),
                  Color(0xFF0A1426),
                  Color(0xFF050914),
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
                    density: widget.quality == LumaQualityTier.high ? 22 : 14,
                  ),
                ),
              ),
            ),
          ),
          if (widget.template.assetPath != null)
            Center(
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
    );
  }
}

class _LumaNetworkPainter extends CustomPainter {
  const _LumaNetworkPainter({
    required this.progress,
    required this.accent,
    required this.density,
  });

  final double progress;
  final Color accent;
  final int density;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final points = <Offset>[];
    for (var i = 0; i < density; i++) {
      final column = i % 5;
      final row = i ~/ 5;
      final phase = progress * math.pi * 2 + i * .73;
      points.add(Offset(
        size.width * (.10 + column * .20) +
            math.sin(phase) * size.width * .018,
        size.height * (.20 + row * .19) +
            math.cos(phase * .83) * size.height * .025,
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
    }

    final horizon = Paint()
      ..color = accent.withOpacity(.08)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height * .52),
      Offset(size.width, size.height * .52),
      horizon,
    );
  }

  @override
  bool shouldRepaint(covariant _LumaNetworkPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accent != accent ||
      oldDelegate.density != density;
}
