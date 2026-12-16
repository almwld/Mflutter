import 'package:flutter/widgets.dart';

import 'vrix_jolt_physics_scene_service.dart';

import 'luma_jolt_world_contract.dart';

LumaJoltWorld createLumaJoltWorld({
  required int seed,
  required String physics,
  required int particleCount,
}) =>
    _UnavailableLumaJoltWorld();

class _UnavailableLumaJoltWorld extends LumaJoltWorld {
  @override
  bool get isAvailable => false;
  @override
  String get engineLabel => 'Jolt unavailable on this platform';
  @override
  VrixJoltPhysicsSceneService? get physicsScene => null;
  @override
  List<Offset> get positions => const <Offset>[];
  @override
  void initialize(Size size) {}
  @override
  void step(double elapsedSeconds) {}
}
