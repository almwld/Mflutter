import 'dart:async';
import 'package:vector_math/vector_math_64.dart';

import 'vrix_jolt_physics_scene_service.dart';

/// Transfers persistent Jolt contact events into XPBD vertex constraints and
/// sends XPBD reaction impulses back to the contacting dynamic Jolt bodies.
///
/// The caller supplies coordinate conversion and nearest-vertex mapping because
/// AR/world transforms belong to the scene owner, not to either solver.
class LumaJoltXpbdContactBridge {
  LumaJoltXpbdContactBridge({
    required this.scene,
    required this.softBodyProxyId,
    required this.resolveVertex,
    required this.setSoftContact,
    required this.clearSoftContact,
    required this.readReactionForces,
    this.worldToSoftBody = _identity,
    this.friction = .5,
    this.compliance = 0,
  }) {
    if (softBodyProxyId.trim().isEmpty ||
        !friction.isFinite ||
        friction < 0 ||
        !compliance.isFinite ||
        compliance < 0) {
      throw ArgumentError('Invalid Jolt/XPBD contact bridge configuration.');
    }
    _subscription = scene.events.listen(_onContact);
  }

  final VrixJoltPhysicsSceneService scene;
  final String softBodyProxyId;
  final int Function(Vector3 softBodyLocalPoint) resolveVertex;
  final void Function({
    required int vertexIndex,
    required List<double> point,
    required List<double> normal,
    required double friction,
    required double compliance,
  }) setSoftContact;
  final void Function(int vertexIndex) clearSoftContact;
  final List<double> Function() readReactionForces;
  final Vector3 Function(Vector3 worldPoint) worldToSoftBody;
  final double friction;
  final double compliance;

  final Map<int, _RigidContact> _contacts = <int, _RigidContact>{};
  late final StreamSubscription<VrixJoltContactEvent> _subscription;
  bool _disposed = false;

  static Vector3 _identity(Vector3 point) => Vector3.copy(point);

  void _onContact(VrixJoltContactEvent event) {
    if (_disposed || event.isSensorBegin || event.isSensorEnd) return;
    final proxyIsA = event.bodyA == softBodyProxyId;
    final proxyIsB = event.bodyB == softBodyProxyId;
    if (!proxyIsA && !proxyIsB) return;

    final rigidBodyId = proxyIsA ? event.bodyB : event.bodyA;
    if (rigidBodyId == null || rigidBodyId == softBodyProxyId) return;
    final localPoint = worldToSoftBody(Vector3.copy(event.point));
    final vertexIndex = resolveVertex(localPoint);

    if (event.isContactEnd) {
      final ended = _contacts.entries
          .where((entry) => entry.value.bodyId == rigidBodyId)
          .map((entry) => entry.key)
          .toList(growable: false);
      for (final endedVertex in ended) {
        _contacts.remove(endedVertex);
        clearSoftContact(endedVertex);
      }
      return;
    }
    if (!event.isContactBegin && !event.isContactStay) return;

    // Jolt's event normal is oriented from body A toward body B. XPBD expects
    // the normal from the rigid surface into the deformable body's free space.
    final normal = Vector3.copy(event.normal);
    if (!proxyIsA) normal.negate();
    if (normal.length2 <= 1e-12) return;
    normal.normalize();

    setSoftContact(
      vertexIndex: vertexIndex,
      point: <double>[localPoint.x, localPoint.y, localPoint.z],
      normal: <double>[normal.x, normal.y, normal.z],
      friction: friction,
      compliance: compliance,
    );
    _contacts[vertexIndex] = _RigidContact(
      bodyId: rigidBodyId,
      worldPoint: Vector3.copy(event.point),
    );
  }

  /// Call after the XPBD step. Converts N to N·s and applies the equal/opposite
  /// response at the Jolt contact point, preserving angular impulse.
  void transferReactionForces(double deltaSeconds) {
    if (_disposed || _contacts.isEmpty || !deltaSeconds.isFinite ||
        deltaSeconds <= 0) return;
    final forces = readReactionForces();
    for (final entry in _contacts.entries) {
      final offset = entry.key * 3;
      if (offset + 2 >= forces.length) continue;
      final impulse = Vector3(
        forces[offset] * deltaSeconds,
        forces[offset + 1] * deltaSeconds,
        forces[offset + 2] * deltaSeconds,
      );
      if (!impulse.x.isFinite || !impulse.y.isFinite ||
          !impulse.z.isFinite || impulse.length2 <= 1e-14) continue;
      try {
        scene.applyImpulseAtPoint(
          entry.value.bodyId,
          impulse,
          entry.value.worldPoint,
        );
      } on StateError {
        // A rigid body may have been removed between event delivery and transfer.
      }
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final vertexIndex in _contacts.keys.toList(growable: false)) {
      clearSoftContact(vertexIndex);
    }
    _contacts.clear();
    unawaited(_subscription.cancel());
  }
}

class _RigidContact {
  const _RigidContact({required this.bodyId, required this.worldPoint});

  final String bodyId;
  final Vector3 worldPoint;
}
