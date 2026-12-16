import 'luma_jolt_world_contract.dart';
import 'luma_jolt_world_stub.dart'
    if (dart.library.ffi) 'luma_jolt_world_native.dart' as implementation;

export 'luma_jolt_world_contract.dart';

LumaJoltWorld createLumaJoltWorld({
  required int seed,
  required String physics,
  required int particleCount,
}) =>
    implementation.createLumaJoltWorld(
      seed: seed,
      physics: physics,
      particleCount: particleCount,
    );
