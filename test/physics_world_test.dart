import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mudabbir_al_asrar/features/shared/graphics/physics/physics_engine.dart';

void main() {
  group('PhysicsWorld', () {
    test('uses bounded fixed steps and advances dynamic particles', () {
      final body = SoftBody(
        positions: Float64List.fromList([0, 0, 0]),
        inverseMasses: Float64List.fromList([1]),
        radii: Float64List.fromList([0.05]),
      );
      final world = PhysicsWorld(fixedTimeStep: 1 / 120);
      world.addBody(body);

      expect(world.advance(1 / 60), 2);
      expect(body.positions[1], lessThan(0));
      expect(body.positions.every((value) => value.isFinite), isTrue);
    });

    test('keeps zero-inverse-mass particles pinned', () {
      final body = SoftBody(
        positions: Float64List.fromList([1, 2, 3]),
        velocities: Float64List.fromList([4, 5, 6]),
        inverseMasses: Float64List.fromList([0]),
        radii: Float64List.fromList([0.05]),
      );
      final world = PhysicsWorld();
      world.addBody(body);
      world.step();

      expect(body.positions, [1, 2, 3]);
      expect(body.velocities, [0, 0, 0]);
    });

    test('projects distance constraints during each solver iteration', () {
      final body = SoftBody(
        positions: Float64List.fromList([0, 0, 0, 2, 0, 0]),
        inverseMasses: Float64List.fromList([1, 1]),
        radii: Float64List.fromList([0, 0]),
        constraints: [
          DistanceConstraint(a: 0, b: 1, restLength: 1, stiffness: 1),
        ],
      );
      final world = PhysicsWorld(
        gravityX: 0,
        gravityY: 0,
        gravityZ: 0,
        constraintIterations: 1,
      );
      world.addBody(body);
      world.step();

      final dx = body.positions[3] - body.positions[0];
      expect(dx.abs(), closeTo(1, 1e-9));
    });

    test('rejects non-finite frame deltas', () {
      final world = PhysicsWorld();
      expect(() => world.advance(double.nan), throwsArgumentError);
      expect(() => world.advance(-0.1), throwsArgumentError);
    });
  });
}
