import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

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
      LumaPhysicsProfile.knowledgeGraph ||
      LumaPhysicsProfile.orbital ||
      LumaPhysicsProfile.fluid =>
        LayoutBuilder(
          builder: (context, constraints) {
            _simulation.initialize(
              Size(constraints.maxWidth, constraints.maxHeight),
            );
            return CustomPaint(
              painter: _XpbdPainter(
                simulation: _simulation,
                accent: widget.accent,
                physics: widget.physics,
              ),
              size: Size.infinite,
            );
          },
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
    required this.physics,
  }) : super(repaint: simulation);

  final LumaXpbdSimulation simulation;
  final Color accent;
  final LumaPhysicsProfile physics;

  @override
  void paint(Canvas canvas, Size size) {
    final points = simulation.positions;
    if (points.length < 2) return;
    final links = Paint()
      ..color = accent.withOpacity(
        physics == LumaPhysicsProfile.knowledgeGraph ? .34 : .2,
      )
      ..strokeWidth = physics == LumaPhysicsProfile.knowledgeGraph ? 1.15 : .8
      ..style = PaintingStyle.stroke;
    final nodes = Paint()..color = accent.withOpacity(.78);

    if (physics == LumaPhysicsProfile.orbital && points.length >= 13) {
      final center = points.first;
      canvas.drawCircle(center, 5.5, nodes);
      for (var orbit = 0; orbit < 3; orbit++) {
        final first = 1 + orbit * 4;
        var radius = 0.0;
        for (var body = 0; body < 4; body++) {
          final point = points[first + body];
          radius += (point - center).distance / 4;
          canvas.drawLine(center, point, links..color = accent.withOpacity(.12));
          canvas.drawCircle(point, 3.0 + orbit * .55, nodes);
        }
        canvas.drawCircle(center, radius, links..color = accent.withOpacity(.32));
      }
      return;
    }

    if (physics == LumaPhysicsProfile.fluid) {
      const columns = 5;
      for (var i = 0; i < points.length; i++) {
        final column = i % columns;
        final row = i ~/ columns;
        if (column + 1 < columns && i + 1 < points.length) {
          canvas.drawLine(points[i], points[i + 1], links);
        }
        if (i + columns < points.length) {
          canvas.drawLine(points[i], points[i + columns], links);
        }
        if (column + 1 < columns && i + columns + 1 < points.length) {
          canvas.drawLine(points[i], points[i + columns + 1], links..color = accent.withOpacity(.10));
        }
        canvas.drawCircle(points[i], 2.3, nodes);
      }
      return;
    }

    final graph = physics == LumaPhysicsProfile.knowledgeGraph;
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
      oldDelegate.physics != physics;
}

