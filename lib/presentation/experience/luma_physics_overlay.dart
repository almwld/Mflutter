import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../presentation/widgets/effects/fluid_background.dart';
import '../../presentation/widgets/effects/particle_effect.dart';
import 'luma_template_catalog.dart';

/// A restrained, non-interactive visual layer driven by each template's
/// declared physics family. Existing screen content remains in the foreground.
class LumaPhysicsOverlay extends StatelessWidget {
  const LumaPhysicsOverlay({
    required this.physics,
    required this.quality,
    required this.accent,
    required this.seed,
    super.key,
  });

  final LumaPhysicsProfile physics;
  final LumaQualityTier quality;
  final Color accent;
  final int seed;

  @override
  Widget build(BuildContext context) {
    if (physics == LumaPhysicsProfile.none) return const SizedBox.shrink();

    final animate = !MediaQuery.of(context).disableAnimations &&
        (quality == LumaQualityTier.high ||
            quality == LumaQualityTier.balanced);
    final opacity = switch (quality) {
      LumaQualityTier.high => .18,
      LumaQualityTier.balanced => .12,
      LumaQualityTier.low => .07,
      LumaQualityTier.powerSave => .035,
    };

    final Widget scene = switch (physics) {
      LumaPhysicsProfile.particles => ParticleEffect(
          particleCount: quality == LumaQualityTier.high ? 22 : 12,
          color: accent,
          speed: quality == LumaQualityTier.high ? .7 : .35,
        ),
      LumaPhysicsProfile.fluid => FluidBackground(
          overlayOnly: true,
          primaryColor: accent,
          secondaryColor: Theme.of(context).colorScheme.secondary,
          child: const SizedBox.expand(),
        ),
      LumaPhysicsProfile.orbital ||
      LumaPhysicsProfile.knowledgeGraph => CustomPaint(
          painter: _LumaSpatialPainter(
            physics: physics,
            accent: accent,
            seed: seed,
          ),
          size: Size.infinite,
        ),
      LumaPhysicsProfile.none => const SizedBox.shrink(),
    };

    return IgnorePointer(
      child: Opacity(
        opacity: opacity,
        child: TickerMode(
          enabled: animate,
          child: scene,
        ),
      ),
    );
  }
}

class _LumaSpatialPainter extends CustomPainter {
  const _LumaSpatialPainter({
    required this.physics,
    required this.accent,
    required this.seed,
  });

  final LumaPhysicsProfile physics;
  final Color accent;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = accent.withOpacity(.62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    final node = Paint()..color = accent.withOpacity(.75);

    if (physics == LumaPhysicsProfile.orbital) {
      final center = Offset(size.width * .82, size.height * .78);
      final radius = math.min(size.width, size.height).toDouble() * .18;
      for (var i = 0; i < 3; i++) {
        final rect = Rect.fromCenter(
          center: center,
          width: radius * (1.5 + i * .65),
          height: radius * (.72 + i * .42),
        );
        canvas.drawOval(rect, line);
        final angle = (seed % 29) * .11 + i * 2.05;
        canvas.drawCircle(
          Offset(
            center.dx + math.cos(angle) * rect.width / 2,
            center.dy + math.sin(angle) * rect.height / 2,
          ),
          2.8 + i * .65,
          node,
        );
      }
      canvas.drawCircle(center, 5.5, node);
      return;
    }

    if (physics == LumaPhysicsProfile.knowledgeGraph) {
      final center = Offset(size.width * .18, size.height * .8);
      final radius = math.min(size.width, size.height).toDouble() * .17;
      final nodes = List.generate(7, (index) {
        final angle = index / 7 * math.pi * 2 + (seed % 19) * .07;
        return Offset(
          center.dx + math.cos(angle) * radius,
          center.dy + math.sin(angle) * radius,
        );
      });
      for (var i = 0; i < nodes.length; i++) {
        canvas.drawLine(nodes[i], nodes[(i + 2) % nodes.length], line);
        canvas.drawLine(
          nodes[i],
          center,
          Paint()
            ..color = accent.withOpacity(.3)
            ..strokeWidth = .8,
        );
        canvas.drawCircle(nodes[i], 3, node);
      }
      canvas.drawCircle(center, 5, node);
    }
  }

  @override
  bool shouldRepaint(covariant _LumaSpatialPainter oldDelegate) =>
      oldDelegate.physics != physics ||
      oldDelegate.accent != accent ||
      oldDelegate.seed != seed;
}
