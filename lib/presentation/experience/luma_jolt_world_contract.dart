import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'vrix_jolt_physics_scene_service.dart';

abstract class LumaJoltWorld extends ChangeNotifier {
  bool get isAvailable;
  String get engineLabel;
  VrixJoltPhysicsSceneService? get physicsScene;
  List<Offset> get positions;
  void initialize(Size size);
  void step(double elapsedSeconds);
}

typedef LumaJoltWorldFactory = LumaJoltWorld Function({
  required int seed,
  required String physics,
  required int particleCount,
});
