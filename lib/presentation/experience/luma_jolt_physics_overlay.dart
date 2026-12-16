import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'luma_template_catalog.dart';
import 'luma_jolt_world.dart';
import 'luma_physics_overlay.dart';

/// Native Jolt rigid-body overlay using the same PhysicsSceneService adapter
/// architecture as VIRIX. Fluid remains on the XPBD soft-constraint solver.
class LumaJoltPhysicsOverlay extends StatefulWidget {
  const LumaJoltPhysicsOverlay({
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
  State<LumaJoltPhysicsOverlay> createState() => _LumaJoltPhysicsOverlayState();
}

class _LumaJoltPhysicsOverlayState extends State<LumaJoltPhysicsOverlay>
    with SingleTickerProviderStateMixin {
  late final LumaJoltWorld _world;
  late final Ticker _ticker;
  Duration? _previousTick;

  @override
  void initState() {
    super.initState();
    _world = createLumaJoltWorld(
      seed: widget.seed,
      physics: widget.physics.name,
      particleCount: widget.quality == LumaQualityTier.high ? 18 : 12,
    );
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration elapsed) {
    final previous = _previousTick;
    _previousTick = elapsed;
    if (previous != null) {
      _world.step((elapsed - previous).inMicroseconds / 1000000);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _world.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motionAllowed = !MediaQuery.of(context).disableAnimations &&
        widget.quality != LumaQualityTier.powerSave &&
        widget.physics != LumaPhysicsProfile.none;
    _ticker.muted = !motionAllowed;
    if (widget.physics == LumaPhysicsProfile.none) {
      return const SizedBox.shrink();
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        _world.initialize(Size(constraints.maxWidth, constraints.maxHeight));
        if (!_world.isAvailable) {
          return LumaPhysicsOverlay(
            physics: widget.physics,
            quality: widget.quality,
            accent: widget.accent,
            seed: widget.seed,
          );
        }
        final opacity = switch (widget.quality) {
          LumaQualityTier.high => .24,
          LumaQualityTier.balanced => .17,
          LumaQualityTier.low => .09,
          LumaQualityTier.powerSave => .035,
        };
        return IgnorePointer(
          child: Opacity(
            opacity: opacity,
            child: TickerMode(
              enabled: motionAllowed,
              child: CustomPaint(
                painter: _LumaJoltPainter(
                  world: _world,
                  accent: widget.accent,
                  network: widget.physics == LumaPhysicsProfile.knowledgeGraph,
                ),
                size: Size.infinite,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LumaJoltPainter extends CustomPainter {
  _LumaJoltPainter({
    required this.world,
    required this.accent,
    required this.network,
  }) : super(repaint: world);

  final LumaJoltWorld world;
  final Color accent;
  final bool network;

  @override
  void paint(Canvas canvas, Size size) {
    final points = world.positions;
    if (points.isEmpty) return;
    final line = Paint()
      ..color = accent.withOpacity(.28)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final node = Paint()..color = accent.withOpacity(.86);
    if (network && points.length > 1) {
      for (var i = 1; i < points.length; i++) {
        canvas.drawLine(points[i - 1], points[i], line);
      }
      for (var i = 0; i < points.length; i += 3) {
        if (i + 3 < points.length) {
          canvas.drawLine(points[i], points[i + 3], line..color = accent.withOpacity(.14));
        }
      }
    }
    for (var i = 0; i < points.length; i++) {
      canvas.drawCircle(points[i], network ? 4.0 : 3.2, node);
      canvas.drawCircle(
        points[i],
        network ? 8.0 : 6.5,
        line..color = accent.withOpacity(.18),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LumaJoltPainter oldDelegate) =>
      oldDelegate.world != world ||
      oldDelegate.accent != accent ||
      oldDelegate.network != network;
}
