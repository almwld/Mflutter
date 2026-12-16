import 'dart:async';

import 'package:vector_math/vector_math_64.dart';

import 'vrix_jolt_physics_scene_service.dart';

/// Transfers persistent Jolt contacts into XPBD vertex constraints and sends
/// XPBD reaction impulses back to the currently selected rigid contact.
///
/// XPBD exposes one rigid contact constraint per soft-body vertex. When more
/// than one rigid body touches the same vertex, this bridge keeps a candidate
/// per rigid body and deterministically selects the deepest active contact.
class LumaJoltXpbdContactBridge {
  LumaJoltXpbdContactBridge({
    required this.scene,
    required this.softBodyProxyIds,
    required this.resolveVertex,
    required this.setSoftContact,
    required this.clearSoftContact,
    required this.readReactionForces,
    this.worldToSoftBody = _identity,
    this.friction = .5,
    this.compliance = 0,
  }) {
    if (softBodyProxyIds.isEmpty || softBodyProxyIds.any((id) => id.trim().isEmpty) ||
        !friction.isFinite ||
        friction < 0 ||
        !compliance.isFinite ||
        compliance < 0) {
      throw ArgumentError('Invalid Jolt/XPBD contact bridge configuration.');
    }
    _subscription = scene.events.listen(_onContact);
  }

  final VrixJoltPhysicsSceneService scene;
  final Set<String> softBodyProxyIds;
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

  // A vertex can be touched by multiple rigid bodies during one frame.
  final Map<int, Map<String, _RigidContact>> _candidates =
      <int, Map<String, _RigidContact>>{};
  final Map<int, _RigidContact> _selected = <int, _RigidContact>{};
  late final StreamSubscription<VrixJoltContactEvent> _subscription;
  bool _disposed = false;

  static Vector3 _identity(Vector3 point) => Vector3.copy(point);

  void _onContact(VrixJoltContactEvent event) {
    if (_disposed) return;
    final removedBodyId = event.removedBodyId;
    if (removedBodyId != null) {
      _removeRigidBodyContacts(removedBodyId);
      return;
    }
    if (event.isSensorBegin || event.isSensorEnd) return;
    final proxyIsA = softBodyProxyIds.contains(event.bodyA);
    final proxyIsB = softBodyProxyIds.contains(event.bodyB);
    if (!proxyIsA && !proxyIsB) return;

    final rigidBodyId = proxyIsA ? event.bodyB : event.bodyA;
    if (rigidBodyId == null || softBodyProxyIds.contains(rigidBodyId)) return;
    final proxyId = proxyIsA ? event.bodyA! : event.bodyB!;

    if (event.isContactEnd) {
      _removeContactPair(rigidBodyId, proxyId);
      return;
    }
    if (!event.isContactBegin && !event.isContactStay) return;

    final localPoint = worldToSoftBody(Vector3.copy(event.point));
    final vertexIndex = resolveVertex(localPoint);
    // One rigid body may touch several proxy samples simultaneously. Track
    // each rigid/proxy pair independently, and move that pair if its nearest
    // XPBD vertex changes, rather than leaving an obsolete constraint behind.
    final contactKey = '$rigidBodyId::$proxyId';
    final staleVertices = <int>[];
    for (final entry in _candidates.entries) {
      if (entry.value.remove(contactKey) != null) staleVertices.add(entry.key);
    }
    for (final staleVertex in staleVertices) {
      final staleCandidates = _candidates[staleVertex];
      if (staleCandidates == null || staleCandidates.isEmpty) {
        _candidates.remove(staleVertex);
        _selected.remove(staleVertex);
        clearSoftContact(staleVertex);
      } else {
        _selectContact(staleVertex);
      }
    }
    final normal = Vector3.copy(event.normal);
    // Jolt's event normal points from body A toward body B. XPBD expects
    // the normal from the rigid surface into the deformable body's free space.
    if (!proxyIsA) normal.negate();
    if (normal.length2 <= 1e-12) return;
    normal.normalize();

    final candidates = _candidates.putIfAbsent(
      vertexIndex,
      () => <String, _RigidContact>{},
    );
    candidates[contactKey] = _RigidContact(
      bodyId: rigidBodyId,
      worldPoint: Vector3.copy(event.point),
      localPoint: Vector3.copy(localPoint),
      normal: normal,
      depth: event.depth.isFinite ? event.depth : 0,
    );
    _selectContact(vertexIndex);
  }

  void _removeContactPair(String bodyId, String proxyId) {
    final contactKey = '$bodyId::$proxyId';
    final affected = <int>[];
    for (final entry in _candidates.entries) {
      if (entry.value.remove(contactKey) != null) affected.add(entry.key);
    }
    _refreshVerticesAfterRemoval(affected);
  }

  void _removeRigidBodyContacts(String bodyId) {
    final affected = <int>[];
    for (final entry in _candidates.entries) {
      final hadContact = entry.value.values.any(
        (contact) => contact.bodyId == bodyId,
      );
      if (hadContact) {
        entry.value.removeWhere((_, contact) => contact.bodyId == bodyId);
        affected.add(entry.key);
      }
    }
    _refreshVerticesAfterRemoval(affected);
  }

  void _refreshVerticesAfterRemoval(Iterable<int> affected) {
    for (final vertexIndex in affected) {
      final candidates = _candidates[vertexIndex];
      if (candidates == null || candidates.isEmpty) {
        _candidates.remove(vertexIndex);
        _selected.remove(vertexIndex);
        clearSoftContact(vertexIndex);
      } else {
        _selectContact(vertexIndex);
      }
    }
  }

  void _selectContact(int vertexIndex) {
    final candidates = _candidates[vertexIndex];
    if (candidates == null || candidates.isEmpty) return;
    _RigidContact? best;
    for (final candidate in candidates.values) {
      if (best == null || candidate.depth > best.depth) best = candidate;
    }
    if (best == null) return;
    _selected[vertexIndex] = best;
    final point = best.localPoint;
    final normal = best.normal;
    setSoftContact(
      vertexIndex: vertexIndex,
      point: <double>[point.x, point.y, point.z],
      normal: <double>[normal.x, normal.y, normal.z],
      friction: friction,
      compliance: compliance,
    );
  }

  /// Call after the XPBD step. Converts reaction forces (N) to impulses (N·s)
  /// and applies the equal/opposite response at the selected Jolt contact point.
  void transferReactionForces(double deltaSeconds) {
    if (_disposed ||
        _selected.isEmpty ||
        !deltaSeconds.isFinite ||
        deltaSeconds <= 0) {
      return;
    }
    final forces = readReactionForces();
    for (final entry in _selected.entries) {
      final offset = entry.key * 3;
      if (offset + 2 >= forces.length) continue;
      final impulse = Vector3(
        forces[offset] * deltaSeconds,
        forces[offset + 1] * deltaSeconds,
        forces[offset + 2] * deltaSeconds,
      );
      if (!impulse.x.isFinite ||
          !impulse.y.isFinite ||
          !impulse.z.isFinite ||
          impulse.length2 <= 1e-14) {
        continue;
      }
      try {
        scene.applyImpulseAtPoint(
          entry.value.bodyId,
          impulse,
          entry.value.worldPoint,
        );
      } on StateError {
        // A rigid body may be removed between event delivery and transfer.
      }
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final vertexIndex in _selected.keys.toList(growable: false)) {
      clearSoftContact(vertexIndex);
    }
    _selected.clear();
    _candidates.clear();
    unawaited(_subscription.cancel());
  }
}

class _RigidContact {
  const _RigidContact({
    required this.bodyId,
    required this.worldPoint,
    required this.localPoint,
    required this.normal,
    required this.depth,
  });

  final String bodyId;
  final Vector3 worldPoint;
  final Vector3 localPoint;
  final Vector3 normal;
  final double depth;
}
