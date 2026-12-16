import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:luma_soft_body/luma_soft_body.dart';

import 'luma_jolt_xpbd_contact_bridge.dart';
import 'vrix_jolt_physics_scene_service.dart';

/// Owns one native tetrahedral XPBD/FEM body and projects its surface to LUMA.
class LumaSoftBodyWorld extends ChangeNotifier {
  VrixSoftBodyFfiEngine? _engine;
  SoftBodyHandle? _body;
  Size _size = Size.zero;
  List<Offset> _positions = const <Offset>[];
  List<double> _localPositions = const <double>[];
  LumaJoltXpbdContactBridge? _contactBridge;
  List<int> _surface = const <int>[];
  List<int> _surfaceVertexIndices = const <int>[];
  String _backend = 'Native XPBD unavailable';
  bool _disposed = false;
  final Set<int> _activeContacts = <int>{};
  final List<String> _joltProxyIds = <String>[];
  final List<int> _joltProxyVertexIndices = <int>[];
  VrixJoltPhysicsSceneService? _joltScene;

  bool get isAvailable => !_disposed && _engine != null && _body != null;
  bool isAttachedToJoltScene(VrixJoltPhysicsSceneService scene) =>
      identical(_joltScene, scene) && _contactBridge != null;
  String get backendName => _backend;
  List<Offset> get positions => _positions;
  List<int> get surfaceTriangles => _surface;
  List<double> get localPositions => _localPositions;

  void initialize(Size size) {
    if (_disposed || size.isEmpty || (_size == size && isAvailable)) return;
    // A layout/quality resize rebuilds the XPBD body. Preserve the owning
    // Jolt scene so its deformable collision proxies are recreated for the
    // replacement body instead of leaving the overlay with a stale attachment.
    final previousJoltScene = _joltScene;
    _release();
    _size = size;
    try {
      final engine = VrixSoftBodyFfiEngine.open();
      _engine = engine;
      final mesh = _createMembraneMesh();
      final body = engine.createBody(
        mesh: mesh,
        material: const SoftBodyMaterial(
          densityKgPerM3: 720,
          youngsModulusPa: 18500,
          poissonRatio: .34,
          damping: .055,
        ),
        config: const SoftBodySolverConfig(
          fixedTimeStepSeconds: 1 / 60,
          solverIterations: 8,
          maxSubSteps: 3,
          selfCollision: false,
        ),
      );
      _body = body;
      for (final index in _anchorIndices) {
        final offset = index * 3;
        engine.setPointTarget(
          body: body,
          vertexIndex: index,
          targetObjectPosition: <double>[
            mesh.positions[offset],
            mesh.positions[offset + 1],
            mesh.positions[offset + 2],
          ],
          compliance: 0,
        );
      }
      _engine = engine;
      _body = body;
      _surface = mesh.surfaceTriangleIndices;
      _surfaceVertexIndices = _surface.toSet().toList()..sort();
      _backend = 'PositionBasedDynamics XPBD/FEM';
      _readState();
      if (previousJoltScene != null && !previousJoltScene.isDisposed) {
        try {
          attachJoltScene(scene: previousJoltScene);
        } catch (_) {
          // Keep the XPBD body usable if Jolt proxy recreation is unavailable.
          _detachJoltScene();
        }
      }
    } catch (_) {
      _release();
      _backend = 'Native XPBD unavailable on this device';
      _positions = const <Offset>[];
    }
    notifyListeners();
  }

  static const int _nx = 5;
  static const int _ny = 4;
  static const int _nz = 2;
  int _index(int x, int y, int z) => (z * _ny + y) * _nx + x;

  List<int> get _anchorIndices => <int>[
        _index(0, _ny - 1, 0),
        _index(_nx - 1, _ny - 1, 0),
        _index(0, _ny - 1, _nz - 1),
        _index(_nx - 1, _ny - 1, _nz - 1),
      ];

  SoftBodyMeshData _createMembraneMesh() {
    final positions = <double>[];
    for (var z = 0; z < _nz; z++) {
      for (var y = 0; y < _ny; y++) {
        for (var x = 0; x < _nx; x++) {
          positions
            ..add(-1.55 + x * .775)
            ..add(-.88 + y * .59)
            ..add(-.16 + z * .32);
        }
      }
    }
    final tetrahedra = <int>[];
    for (var z = 0; z < _nz - 1; z++) {
      for (var y = 0; y < _ny - 1; y++) {
        for (var x = 0; x < _nx - 1; x++) {
          final a = _index(x, y, z);
          final b = _index(x + 1, y, z);
          final c = _index(x + 1, y + 1, z);
          final d = _index(x, y + 1, z);
          final e = _index(x, y, z + 1);
          final f = _index(x + 1, y, z + 1);
          final g = _index(x + 1, y + 1, z + 1);
          final h = _index(x, y + 1, z + 1);
          tetrahedra.addAll(<int>[
            a, b, c, g, a, c, d, g, a, d, h, g,
            a, h, e, g, a, e, f, g, a, f, b, g,
          ]);
        }
      }
    }
    final faces = <String, List<int>>{};
    final counts = <String, int>{};
    for (var i = 0; i < tetrahedra.length; i += 4) {
      final v = tetrahedra.sublist(i, i + 4);
      final candidates = <List<int>>[
        <int>[v[0], v[2], v[1]],
        <int>[v[0], v[1], v[3]],
        <int>[v[1], v[2], v[3]],
        <int>[v[2], v[0], v[3]],
      ];
      for (final face in candidates) {
        final key = (List<int>.of(face)..sort()).join(':');
        faces[key] = face;
        counts.update(key, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    final surface = <int>[];
    for (final entry in faces.entries) {
      if (counts[entry.key] == 1) surface.addAll(entry.value);
    }
    return SoftBodyMeshData(
      positions: positions,
      tetrahedronIndices: tetrahedra,
      surfaceTriangleIndices: surface,
    );
  }

  /// Connects this XPBD body to the same Jolt scene that owns rigid bodies.
  /// Jolt contact events are converted to XPBD vertex constraints; XPBD
  /// reaction forces are returned to Jolt as point impulses on the next tick.
  void attachJoltScene({
    required VrixJoltPhysicsSceneService scene,
    Vector3 Function(Vector3 worldPoint)? worldToSoftBody,
  }) {
    if (identical(_joltScene, scene) && _contactBridge != null) return;
    _detachJoltScene();
    _joltScene = scene;
    final positions = _localPositions;
    // Only boundary vertices belong to the deformable collision surface.
    // Interior tetrahedral nodes must never become rigid collision obstacles.
    for (final vertexIndex in _surfaceVertexIndices) {
      final offset = vertexIndex * 3;
      if (offset + 2 >= positions.length) continue;
      final id = 'luma-soft-proxy-$vertexIndex';
      scene.addKinematicSphere(
        id: id,
        worldTransform: Matrix4.translationValues(
          positions[offset], positions[offset + 1], positions[offset + 2],
        ),
        // Adjacent membrane samples are 0.59–0.775 m apart. Overlapping
        // rounded samples provide continuous coverage without internal nodes.
        radius: .39,
        friction: .72,
      );
      _joltProxyIds.add(id);
      _joltProxyVertexIndices.add(vertexIndex);
    }
    _contactBridge = LumaJoltXpbdContactBridge(
      scene: scene,
      softBodyProxyIds: _joltProxyIds.toSet(),
      resolveVertex: _nearestVertex,
      setSoftContact: setRigidContact,
      clearSoftContact: clearRigidContact,
      readReactionForces: readRigidReactionForces,
      worldToSoftBody: worldToSoftBody ?? (point) => Vector3.copy(point),
    );
  }

  int _nearestVertex(Vector3 point) {
    final positions = _localPositions;
    if (positions.length < 3) return 0;
    var nearest = 0;
    var nearestDistance = double.infinity;
    for (final vertexIndex in _surfaceVertexIndices) {
      final i = vertexIndex * 3;
      if (i + 2 >= positions.length) continue;
      final dx = positions[i] - point.x;
      final dy = positions[i + 1] - point.y;
      final dz = positions[i + 2] - point.z;
      final distance = dx * dx + dy * dy + dz * dz;
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearest = vertexIndex;
      }
    }
    return nearest;
  }

  /// Adds or refreshes a rigid-surface contact supplied by the Jolt world.
  /// The contact point and normal are expressed in the soft body's local metres;
  /// the normal points from the rigid surface into the deformable body.
  void setRigidContact({
    required int vertexIndex,
    required List<double> point,
    required List<double> normal,
    double friction = 0.5,
    double compliance = 0,
  }) {
    final engine = _engine;
    final body = _body;
    if (_disposed || engine == null || body == null) return;
    engine.setContact(
      body: body,
      vertexIndex: vertexIndex,
      point: point,
      normal: normal,
      friction: friction,
      compliance: compliance,
    );
    _activeContacts.add(vertexIndex);
  }

  /// Removes a contact when Jolt reports that the rigid collision has ended.
  void clearRigidContact(int vertexIndex) {
    final engine = _engine;
    final body = _body;
    if (engine == null || body == null || !_activeContacts.remove(vertexIndex)) return;
    engine.clearContact(body: body, vertexIndex: vertexIndex);
  }

  /// Reads XPBD's accumulated reaction forces (newtons), packed XYZ per vertex.
  /// The Jolt bridge converts these to impulses using the fixed simulation step.
  List<double> readRigidReactionForces() {
    final engine = _engine;
    final body = _body;
    if (_disposed || engine == null || body == null) return const <double>[];
    return engine.readReactionForces(body);
  }

  int? _draggedVertex;
  double _dragDepthOrigin = 0;

  /// Begins a direct-manipulation grab on the nearest unanchored membrane vertex.
  /// Screen coordinates are converted back to the mesh's object-local metres.
  bool beginDrag(Offset screenPoint) {
    final engine = _engine;
    final body = _body;
    if (_disposed || engine == null || body == null || _positions.isEmpty) {
      return false;
    }
    final anchored = _anchorIndices.toSet();
    var nearest = -1;
    var nearestDistance = 52.0 * 52.0;
    for (var i = 0; i < _positions.length; i++) {
      if (anchored.contains(i)) continue;
      final distance = (_positions[i] - screenPoint).distanceSquared;
      if (distance < nearestDistance) {
        nearest = i;
        nearestDistance = distance;
      }
    }
    if (nearest < 0) return false;
    _draggedVertex = nearest;
    _dragDepthOrigin = _localPositions[nearest * 3 + 2];
    updateDrag(screenPoint);
    return true;
  }

  /// Moves the currently grabbed vertex using a compliant point target.
  void updateDrag(Offset screenPoint, {double depthOffsetMeters = 0}) {
    final engine = _engine;
    final body = _body;
    final vertex = _draggedVertex;
    if (_disposed || engine == null || body == null || vertex == null ||
        !screenPoint.dx.isFinite || !screenPoint.dy.isFinite ||
        !depthOffsetMeters.isFinite) {
      return;
    }
    final scale = math.min(_size.width / 4.5, _size.height / 3.35);
    if (!scale.isFinite || scale <= 0) return;
    final offset = vertex * 3;
    if (offset + 2 >= _localPositions.length) return;
    final center = Offset(_size.width / 2, _size.height * .49);
    engine.setPointTarget(
      body: body,
      vertexIndex: vertex,
      targetObjectPosition: <double>[
        (screenPoint.dx - center.dx) / scale,
        (center.dy - screenPoint.dy) / scale,
        _dragDepthOrigin + depthOffsetMeters,
      ],
      compliance: 0.00002,
    );
  }

  /// Releases the point target while leaving the soft body simulation alive.
  void endDrag() {
    final engine = _engine;
    final body = _body;
    final vertex = _draggedVertex;
    _draggedVertex = null;
    _dragDepthOrigin = 0;
    if (engine == null || body == null || vertex == null) return;
    try {
      engine.clearPointTarget(body: body, vertexIndex: vertex);
    } catch (_) {
      // The body may have been rebuilt during a layout/quality transition.
    }
  }

  /// Moves the Jolt kinematic collision samples to the latest XPBD mesh pose.
  /// Call before advancing Jolt so rigid bodies collide against this frame's
  /// deformable surface rather than a stale/static proxy.
  void syncJoltCollisionProxies(double deltaSeconds) {
    final scene = _joltScene;
    if (scene == null || scene.isDisposed || _joltProxyIds.isEmpty ||
        !deltaSeconds.isFinite || deltaSeconds <= 0) return;
    final positions = _localPositions;
    final count = math.min(
      _joltProxyIds.length,
      _joltProxyVertexIndices.length,
    );
    for (var proxy = 0; proxy < count; proxy++) {
      final offset = _joltProxyVertexIndices[proxy] * 3;
      if (offset + 2 >= positions.length) continue;
      scene.moveKinematic(
        _joltProxyIds[proxy],
        Matrix4.translationValues(
          positions[offset], positions[offset + 1], positions[offset + 2],
        ),
        deltaSeconds: deltaSeconds,
      );
    }
  }

  void step(double elapsedSeconds) {
    final engine = _engine;
    final body = _body;
    if (_disposed || engine == null || body == null ||
        !elapsedSeconds.isFinite || elapsedSeconds <= 0) return;
    try {
      final delta = elapsedSeconds.clamp(0, 1 / 20).toDouble();
      engine.step(delta);
      _readState();
      _contactBridge?.transferReactionForces(delta);
      notifyListeners();
    } catch (_) {
      _release();
      _backend = 'Native XPBD stopped safely';
      notifyListeners();
    }
  }

  void _readState() {
    final engine = _engine;
    final body = _body;
    if (engine == null || body == null || _size.isEmpty) return;
    final state = engine.readState(body);
    final scale = math.min(_size.width / 4.5, _size.height / 3.35);
    final center = Offset(_size.width / 2, _size.height * .49);
    final mapped = <Offset>[];
    for (var i = 0; i < state.positions.length; i += 3) {
      mapped.add(Offset(
        center.dx + state.positions[i] * scale,
        center.dy - state.positions[i + 1] * scale,
      ));
    }
    _localPositions = state.positions;
    _positions = mapped;
  }

  /// Detaches the contact bridge and removes every kinematic proxy from
  /// its owning Jolt world. This also handles reattaching to a replacement
  /// scene without leaking bodies into the previous world.
  void _detachJoltScene() {
    _contactBridge?.dispose();
    _contactBridge = null;
    final scene = _joltScene;
    _joltScene = null;
    if (scene != null && !scene.isDisposed) {
      for (final id in _joltProxyIds) {
        try {
          scene.removeBody(id);
        } catch (_) {
          // The owning scene may already be tearing down.
        }
      }
    }
    _joltProxyIds.clear();
    _joltProxyVertexIndices.clear();
  }

  void _release() {
    endDrag();
    _detachJoltScene();
    final engine = _engine;
    final body = _body;
    _engine = null;
    _body = null;
    if (engine != null) {
      if (body != null) {
        try { engine.removeBody(body); } catch (_) {}
      }
      engine.dispose();
    }
    _activeContacts.clear();
    _positions = const <Offset>[];
    _localPositions = const <double>[];
    _surface = const <int>[];
    _surfaceVertexIndices = const <int>[];
  }

  @override
  void dispose() {
    _disposed = true;
    _release();
    super.dispose();
  }
}
