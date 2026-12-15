import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../widgets/effects/fluid_background.dart';
import 'luma_template_catalog.dart';
import 'luma_xpbd_simulation.dart';

/// XPBD-backed particle and knowledge-network layer. Orbital and fluid modes
/// remain visual effects; this class does not pretend to provide Jolt rigid bodies.
class LumaPhysicsOverlay extends StatefulWidget {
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
  State<LumaPhysicsOverlay> createState() => _LumaPhysicsOverlayState();
}

class _LumaPhysicsOverlayState extends State<LumaPhysicsOverlay>
    with SingleTickerProviderStateMixin {
  late LumaXpbdSimulation _simulation;
  late final Ticker _ticker;
  Duration? _previousTick;

  LumaXpbdSimulation _newSimulation() => LumaXpbdSimulation(
        seed: widget.seed,
        physics: widget.physics.name,
        particleCount: widget.quality == LumaQualityTier.high ? 22 : 14,
      );

  @override
  void initState() {
    super.initState();
    _simulation = _newSimulation();
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration elapsed) {
    final previous = _previousTick;
    _previousTick = elapsed;
    if (previous != null) {
      _simulation.step((elapsed - previous).inMicroseconds / 1000000);
    }
  }

  @override
  void didUpdateWidget(covariant LumaPhysicsOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seed != widget.seed ||
        oldWidget.physics != widget.physics ||
        oldWidget.quality != widget.quality) {
      _simulation.dispose();
      _simulation = _newSimulation();
      _previousTick = null;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _simulation.dispose();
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

    final opacity = switch (widget.quality) {
      LumaQualityTier.high => .22,
      LumaQualityTier.balanced => .15,
      LumaQualityTier.low => .08,
      LumaQualityTier.powerSave => .035,
    };

    final Widget scene = switch (widget.physics) {
      LumaPhysicsProfile.particles ||
      LumaPhysicsProfile.knowledgeGraph =>
        LayoutBuilder(
          builder: (context, constraints) {
            _simulation.initialize(
              Size(constraints.maxWidth, constraints.maxHeight),
            );
            return CustomPaint(
              painter: _XpbdPainter(
                simulation: _simulation,
                accent: widget.accent,
                graph: widget.physics == LumaPhysicsProfile.knowledgeGraph,
              ),
              size: Size.infinite,
            );
          },
        ),
      LumaPhysicsProfile.orbital => CustomPaint(
          painter: _OrbitalPainter(
            accent: widget.accent,
            seed: widget.seed,
          ),
          size: Size.infinite,
        ),
      LumaPhysicsProfile.fluid => FluidBackground(
          overlayOnly: true,
          primaryColor: widget.accent,
          secondaryColor: Theme.of(context).colorScheme.secondary,
          child: const SizedBox.expand(),
        ),
      LumaPhysicsProfile.none => const SizedBox.shrink(),
    };

    return IgnorePointer(
      child: Opacity(
        opacity: opacity,
        child: TickerMode(enabled: motionAllowed, child: scene),
      ),
    );
  }
}

class _XpbdPainter extends CustomPainter {
  _XpbdPainter({
    required this.simulation,
    required this.accent,
    required this.graph,
  }) : super(repaint: simulation);

  final LumaXpbdSimulation simulation;
  final Color accent;
  final bool graph;

  @override
  void paint(Canvas canvas, Size size) {
    final points = simulation.positions;
    if (points.length < 2) return;

    final links = Paint()
      ..color = accent.withOpacity(graph ? .34 : .2)
      ..strokeWidth = graph ? 1.15 : .8
      ..style = PaintingStyle.stroke;
    final nodes = Paint()..color = accent.withOpacity(.78);

    for (var i = 0; i < points.length; i++) {
      canvas.drawLine(points[i], points[(i + 1) % points.length], links);
      if (graph && i + 3 < points.length && i.isEven) {
        canvas.drawLine(points[i], points[(i + 3) % points.length], links);
      }
      canvas.drawCircle(points[i], graph ? 3.2 : 2.5, nodes);
    }
  }

  @override
  bool shouldRepaint(covariant _XpbdPainter oldDelegate) =>
      oldDelegate.simulation != simulation ||
      oldDelegate.accent != accent ||
      oldDelegate.graph != graph;
}

class _OrbitalPainter extends CustomPainter {
  const _OrbitalPainter({required this.accent, required this.seed});

  final Color accent;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .82, size.height * .78);
    final radius = math.min(size.width, size.height) * .18;
    final orbit = Paint()
      ..color = accent.withOpacity(.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final body = Paint()..color = accent.withOpacity(.72);

    for (var i = 0; i < 3; i++) {
      final rect = Rect.fromCenter(
        center: center,
        width: radius * (1.5 + i * .65),
        height: radius * (.72 + i * .42),
      );
      canvas.drawOval(rect, orbit);
      final angle = (seed % 29) * .11 + i * 2.05;
      canvas.drawCircle(
        Offset(
          center.dx + math.cos(angle) * rect.width / 2,
          center.dy + math.sin(angle) * rect.height / 2,
        ),
        2.8 + i * .65,
        body,
      );
    }
    canvas.drawCircle(center, 5.5, body);
  }

  @override
  bool shouldRepaint(covariant _OrbitalPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.seed != seed;
}
