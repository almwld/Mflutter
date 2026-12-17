import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:vector_math/vector_math_64.dart';

import 'vrix_jolt_physics_scene_service.dart';
import 'luma_jolt_world_contract.dart';

LumaJoltWorld createLumaJoltWorld({
  required int seed,
  required String physics,
  required int particleCount,
}) =>
    _NativeLumaJoltWorld(seed: seed, physics: physics, particleCount: particleCount);

class _NativeLumaJoltWorld extends LumaJoltWorld {
  _NativeLumaJoltWorld({
    required this.seed,
    required this.physics,
    required this.particleCount,
  });

  final int seed;
  final String physics;
  final int particleCount;
  VrixJoltPhysicsSceneService? _scene;
  Size _size = Size.zero;
  List<Offset> _positions = const <Offset>[];
  final List<String> _bodyIds = <String>[];
  bool _initialized = false;
  String _engineLabel = 'Jolt not initialized';

  @override
  bool get isAvailable => _initialized && _scene != null && !_scene!.isDisposed;
  @override
  String get engineLabel => _engineLabel;
  @override
  VrixJoltPhysicsSceneService? get physicsScene => _scene;
  @override
  List<Offset> get positions => _positions;

  @override
  void initialize(Size size) {
    if (size.isEmpty || (_initialized && _size == size)) return;
    _disposeScene();
    _size = size;
    try {
      final scene = VrixJoltPhysicsSceneService(
        fixedStepSeconds: 1 / 60,
        maxSubSteps: 4,
        collisionSteps: 2,
        maxBodies: 96,
        reportContactStay: true,
      );
      _scene = scene;
      _engineLabel = scene.engineLabel;
      final scale = math.min(size.width / 8.4, size.height / 10.5);
      final halfWidth = size.width / (2 * scale);
      scene.addStaticBox(
        id: 'luma-floor',
        worldTransform: Matrix4.translationValues(0, -size.height / (2 * scale) + .18, 0),
        halfExtents: Vector3(halfWidth + .5, .18, .5),
        friction: .82,
      );
      scene.addStaticBox(
        id: 'luma-wall-left',
        worldTransform: Matrix4.translationValues(-halfWidth - .18, 0, 0),
        halfExtents: Vector3(.18, size.height / (2 * scale), .5),
      );
      scene.addStaticBox(
        id: 'luma-wall-right',
        worldTransform: Matrix4.translationValues(halfWidth + .18, 0, 0),
        halfExtents: Vector3(.18, size.height / (2 * scale), .5),
      );

      final random = math.Random(seed);
      final count = particleCount.clamp(8, 24).toInt();
      final center = Vector3(0, 0, 0);
      if (physics == 'orbital') {
        scene.addStaticBox(
          id: 'luma-orbit-anchor',
          worldTransform: Matrix4.identity(),
          halfExtents: Vector3(.22, .22, .22),
          friction: .4,
        );
      }
      for (var i = 0; i < count; i++) {
        final angle = i / count * math.pi * 2;
        final ring = .9 + (i % 3) * .72;
        final x = physics == 'orbital'
            ? math.cos(angle) * ring
            : (random.nextDouble() - .5) * math.min(halfWidth * 1.25, 5.4);
        final y = physics == 'orbital'
            ? math.sin(angle) * ring
            : size.height / (2 * scale) * (.35 + random.nextDouble() * .5);
        final id = 'luma-body-$i';
        final velocity = physics == 'orbital'
            ? Vector3(-math.sin(angle) * 1.8, math.cos(angle) * 1.8, 0)
            : Vector3((random.nextDouble() - .5) * .8, 0, 0);
        scene.addDynamicSphere(
          id: id,
          worldTransform: Matrix4.translationValues(x, y, 0),
          radius: physics == 'knowledgeGraph' ? .15 : .19,
          friction: .42,
          restitution: .16,
          mass: .35,
        );
        // The sphere helper has no velocity argument; apply the initial
        // orbital/tangential velocity through the scene API after creation.
        scene.setLinearVelocity(id, velocity);
        _bodyIds.add(id);
        if (physics == 'orbital') {
          try {
            scene.createJoint(
              id: 'luma-orbit-joint-$i',
              bodyA: id,
              bodyB: 'luma-orbit-anchor',
              kind: VrixJoltJointKind.distance,
              pointA: Vector3(x, y, 0),
              pointB: center,
              springFrequency: 1.6,
              springDamping: .82,
            );
          } catch (_) {
            // Keep the rigid-body scene usable if a particular joint is rejected.
          }
        } else if (physics == 'knowledgeGraph' && i > 0) {
          try {
            scene.createJoint(
              id: 'luma-network-joint-$i',
              bodyA: _bodyIds[i - 1],
              bodyB: id,
              kind: VrixJoltJointKind.distance,
              springFrequency: 1.1,
              springDamping: .75,
            );
          } catch (_) {
            // The visual graph remains available without an optional link.
          }
        }
      }
      _initialized = true;
      _readPositions();
    } catch (_) {
      _disposeScene();
      _initialized = false;
      _engineLabel = 'Jolt initialization unavailable';
      _positions = const <Offset>[];
    }
    notifyListeners();
  }

  @override
  void step(double elapsedSeconds) {
    final scene = _scene;
    if (!isAvailable || scene == null || !elapsedSeconds.isFinite) return;
    try {
      scene.advance(elapsedSeconds.clamp(0, 1 / 15).toDouble());
      scene.drainEvents(maxEvents: 256);
      _readPositions();
      notifyListeners();
    } catch (_) {
      _disposeScene();
      _initialized = false;
      _engineLabel = 'Jolt runtime stopped safely';
      notifyListeners();
    }
  }

  void _readPositions() {
    final scene = _scene;
    if (scene == null || _size.isEmpty) return;
    final scale = math.min(_size.width / 8.4, _size.height / 10.5);
    final center = Offset(_size.width / 2, _size.height / 2);
    _positions = <Offset>[
      for (final id in _bodyIds)
        () {
          final translation = scene.bodyWorldTransform(id).getTranslation();
          return Offset(
            center.dx + translation.x * scale,
            center.dy - translation.y * scale,
          );
        }(),
    ];
  }

  void _disposeScene() {
    final scene = _scene;
    _scene = null;
    if (scene != null && !scene.isDisposed) scene.dispose();
    _bodyIds.clear();
    _positions = const <Offset>[];
  }

  @override
  void dispose() {
    _disposeScene();
    super.dispose();
  }
}
