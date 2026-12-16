import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'luma_template_catalog.dart';
import 'luma_hand_landmark_source.dart';
import 'luma_physics_overlay.dart';
import 'luma_soft_body_world.dart';
import 'luma_jolt_world.dart';
import 'vrix_jolt_physics_scene_service.dart';

/// Native tetrahedral XPBD/FEM overlay; the Dart solver remains a safe fallback.
class LumaSoftBodyOverlay extends StatefulWidget {
  const LumaSoftBodyOverlay({
    required this.quality,
    required this.accent,
    required this.seed,
    this.handCameraFrames,
    this.handSensorOrientation = 0,
    this.handMirrorHorizontally = true,
    super.key,
  });

  final LumaQualityTier quality;
  final Color accent;
  final int seed;
  final Stream<CameraImage>? handCameraFrames;
  final int handSensorOrientation;
  final bool handMirrorHorizontally;

  @override
  State<LumaSoftBodyOverlay> createState() => _LumaSoftBodyOverlayState();
}

class _LumaSoftBodyOverlayState extends State<LumaSoftBodyOverlay>
    with SingleTickerProviderStateMixin {
  late final LumaSoftBodyWorld _world;
  late final LumaJoltWorld _joltWorld;
  VrixJoltPhysicsSceneService? _attachedJoltScene;
  late final Ticker _ticker;
  Duration? _previousTick;
  bool _isDragging = false;
  LumaHandLandmarkSource? _handSource;
  StreamSubscription<CameraImage>? _handFrameSubscription;
  Size _handViewport = Size.zero;

  @override
  void initState() {
    super.initState();
    _world = LumaSoftBodyWorld();
    _joltWorld = createLumaJoltWorld(
      seed: widget.seed,
      physics: 'fluid',
      particleCount: 12,
    );
    _ticker = createTicker(_tick)..start();
    if (widget.handCameraFrames != null) {
      _handSource = LumaHandLandmarkSource(
        world: _world,
        mirrorHorizontally: widget.handMirrorHorizontally,
      );
      unawaited(_startHandTracking());
    }
  }

  Future<void> _startHandTracking() async {
    final source = _handSource;
    if (source == null) return;
    try {
      await source.initialize();
      if (!mounted || !identical(source, _handSource)) return;
      _subscribeHandFrames();
    } catch (_) {
      // Keep touch interaction and the camera preview available if the
      // native MediaPipe delegate cannot initialize on this device.
    }
  }

  void _subscribeHandFrames() {
    unawaited(_handFrameSubscription?.cancel());
    final frames = widget.handCameraFrames;
    if (frames == null || _handSource?.isReady != true) return;
    _handFrameSubscription = frames.listen((image) {
      final source = _handSource;
      final viewport = _handViewport;
      if (!mounted || source?.isReady != true || viewport.isEmpty) return;
      source!.processCameraFrame(
        image,
        sensorOrientation: widget.handSensorOrientation,
        viewport: viewport,
      );
    });
  }

  void _tick(Duration elapsed) {
    final previous = _previousTick;
    _previousTick = elapsed;
    if (previous != null) {
      // Keep the overlay, XPBD solver and Jolt kinematic-proxy updates
      // on one shared maximum timestep. LumaSoftBodyWorld also caps its
      // native solver at 1/20 s; allowing a larger delta here would make
      // proxy motion and Jolt's accumulator advance farther than XPBD.
      final delta = ((elapsed - previous).inMicroseconds / 1000000)
          .clamp(0, 1 / 20)
          .toDouble();
      if (delta <= 0) return;
      // Clamp the shared frame delta before both engines consume it. This
      // prevents a background/resume pause from giving kinematic proxies a
      // different effective timestep than Jolt's fixed-step accumulator.
      // Advance XPBD first so Jolt receives collision proxies at the
      // current deformable pose, not the previous frame's vertex positions.
      _world.step(delta);
      _world.syncJoltCollisionProxies(delta);
      _joltWorld.step(delta);
    }
  }

  @override
  void didUpdateWidget(covariant LumaSoftBodyOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.handMirrorHorizontally != widget.handMirrorHorizontally) {
      unawaited(_handFrameSubscription?.cancel());
      _handFrameSubscription = null;
      final previous = _handSource;
      _handSource = LumaHandLandmarkSource(
        world: _world,
        mirrorHorizontally: widget.handMirrorHorizontally,
      );
      unawaited(previous?.dispose());
      unawaited(_startHandTracking());
      return;
    }
    if (oldWidget.handCameraFrames != widget.handCameraFrames ||
        oldWidget.handSensorOrientation != widget.handSensorOrientation) {
      _subscribeHandFrames();
    }
  }

  @override
  void dispose() {
    unawaited(_handFrameSubscription?.cancel());
    unawaited(_handSource?.dispose());
    _handFrameSubscription = null;
    _handSource = null;
    _ticker.dispose();
    if (_isDragging) _world.endDrag();
    _world.dispose();
    _joltWorld.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motionAllowed = !MediaQuery.of(context).disableAnimations &&
        widget.quality != LumaQualityTier.powerSave;
    _ticker.muted = !motionAllowed;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        _handViewport = size;
        _world.initialize(size);
        _joltWorld.initialize(size);
        final rigidScene = _joltWorld.physicsScene;
        if (_world.isAvailable &&
            rigidScene != null &&
            (!identical(_attachedJoltScene, rigidScene) ||
                !_world.isAttachedToJoltScene(rigidScene))) {
          try {
            _world.attachJoltScene(scene: rigidScene);
            _attachedJoltScene = rigidScene;
          } catch (_) {
            _attachedJoltScene = null;
          }
        }
        return AnimatedBuilder(
          animation: _world,
          builder: (context, _) {
            _ticker.muted = !motionAllowed || !_world.isAvailable;
            if (!_world.isAvailable) {
              return LumaPhysicsOverlay(
                physics: LumaPhysicsProfile.fluid,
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
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (details) {
                _isDragging = _world.beginDrag(details.localPosition);
              },
              onPanUpdate: (details) {
                if (_isDragging) _world.updateDrag(details.localPosition);
              },
              onPanEnd: (_) {
                if (_isDragging) _world.endDrag();
                _isDragging = false;
              },
              onPanCancel: () {
                if (_isDragging) _world.endDrag();
                _isDragging = false;
              },
              child: Opacity(
                opacity: opacity,
                child: TickerMode(
                  enabled: motionAllowed,
                  child: CustomPaint(
                    painter: _LumaSoftBodyPainter(world: _world, accent: widget.accent),
                    size: Size.infinite,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _LumaSoftBodyPainter extends CustomPainter {
  _LumaSoftBodyPainter({required this.world, required this.accent})
      : super(repaint: world);

  final LumaSoftBodyWorld world;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final points = world.positions;
    final triangles = world.surfaceTriangles;
    if (points.isEmpty || triangles.isEmpty) return;
    final fill = Paint()
      ..color = accent.withOpacity(.10)
      ..style = PaintingStyle.fill;
    final edge = Paint()
      ..color = accent.withOpacity(.42)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (var i = 0; i + 2 < triangles.length; i += 3) {
      final a = points[triangles[i]];
      final b = points[triangles[i + 1]];
      final c = points[triangles[i + 2]];
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(c.dx, c.dy)
        ..close();
      canvas.drawPath(path, fill);
      canvas.drawPath(path, edge);
    }
  }

  @override
  bool shouldRepaint(covariant _LumaSoftBodyPainter oldDelegate) =>
      oldDelegate.world != world || oldDelegate.accent != accent;
}
