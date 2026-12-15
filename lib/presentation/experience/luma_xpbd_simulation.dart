import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Deterministic XPBD distance-constraint simulation for LUMA overlays.
class LumaXpbdSimulation extends ChangeNotifier {
  LumaXpbdSimulation({required this.seed, required this.physics, required this.particleCount});
  final int seed;
  final String physics;
  final int particleCount;
  final List<_Particle> _particles = [];
  final List<_DistanceConstraint> _constraints = [];
  Size _size = Size.zero;
  double _time = 0;

  List<Offset> get positions => List<Offset>.unmodifiable(_particles.map((p) => p.position));

  void initialize(Size size) {
    if (size.isEmpty || (_size == size && _particles.isNotEmpty)) return;
    _size = size;
    _particles.clear();
    _constraints.clear();
    final random = math.Random(seed);
    final center = Offset(size.width * .5, size.height * .48);
    final baseRadius = math.min(size.width, size.height) * .19;

    if (physics == 'fluid') {
      const columns = 5;
      const rows = 4;
      final spacingX = math.min(size.width * .105, 54.0);
      final spacingY = math.min(size.height * .075, 58.0);
      final origin = Offset(center.dx - spacingX * (columns - 1) / 2,
          center.dy - spacingY * (rows - 1) / 2);
      for (var row = 0; row < rows; row++) {
        for (var column = 0; column < columns; column++) {
          final jitter = Offset((random.nextDouble() - .5) * 2,
              (random.nextDouble() - .5) * 2);
          _particles.add(_Particle(
            origin + Offset(column * spacingX, row * spacingY) + jitter,
          ));
        }
      }
      for (var row = 0; row < rows; row++) {
        for (var column = 0; column < columns; column++) {
          final index = row * columns + column;
          if (column + 1 < columns) _addConstraint(index, index + 1, .0018);
          if (row + 1 < rows) _addConstraint(index, index + columns, .0018);
          if (row + 1 < rows && column + 1 < columns) {
            _addConstraint(index, index + columns + 1, .006);
            _addConstraint(index + 1, index + columns, .006);
          }
        }
      }
    } else if (physics == 'orbital') {
      _particles.add(_Particle(center, inverseMass: 0));
      const bodiesPerOrbit = 4;
      for (var orbit = 0; orbit < 3; orbit++) {
        final radius = baseRadius * (.48 + orbit * .34);
        final first = _particles.length;
        for (var body = 0; body < bodiesPerOrbit; body++) {
          final angle = body / bodiesPerOrbit * math.pi * 2 + orbit * .28;
          final wobble = .98 + random.nextDouble() * .04;
          _particles.add(_Particle(center + Offset(
            math.cos(angle) * radius * wobble,
            math.sin(angle) * radius * wobble,
          )));
        }
        for (var body = 0; body < bodiesPerOrbit; body++) {
          final index = first + body;
          _addConstraint(0, index, .00035);
          _addConstraint(index, first + (body + 1) % bodiesPerOrbit, .003);
        }
      }
    } else {
      final count = particleCount.clamp(8, 28).toInt();
      for (var i = 0; i < count; i++) {
        final angle = i / count * math.pi * 2;
        final wobble = .78 + random.nextDouble() * .34;
        _particles.add(_Particle(center + Offset(
          math.cos(angle) * baseRadius * wobble,
          math.sin(angle) * baseRadius * wobble,
        )));
      }
      for (var i = 0; i < count; i++) {
        _addConstraint(i, (i + 1) % count, .0015);
        if (count > 10) _addConstraint(i, (i + 3) % count, .004);
        if (i % 3 == 0) _addConstraint(i, (i + count ~/ 2) % count, .008);
      }
    }
    _time = 0;
  }

  void _addConstraint(int a, int b, double compliance) {
    if (a == b) return;
    _constraints.add(_DistanceConstraint(
      a, b, (_particles[a].position - _particles[b].position).distance, compliance));
  }

  void step(double elapsedSeconds) {
    if (_particles.isEmpty || _size.isEmpty) return;
    final dt = elapsedSeconds.clamp(1 / 240, 1 / 30).toDouble();
    _time += dt;
    final center = Offset(_size.width * .5, _size.height * .48);
    final gravity = physics == 'orbital'
        ? Offset.zero
        : physics == 'fluid'
            ? const Offset(0, 12)
            : const Offset(0, 7.5);

    for (final p in _particles) {
      if (p.inverseMass == 0) {
        p.previous = p.position;
        continue;
      }
      final current = p.position;
      final velocity = (current - p.previous) * .992;
      p.previous = current;
      final pulse = Offset(
        math.sin(_time * 1.25 + p.phase) * 2,
        math.cos(_time * .9 + p.phase) * 1.4,
      );
      var acceleration = gravity + pulse;
      if (physics == 'orbital') {
        final radial = current - center;
        acceleration = Offset(-radial.dy, radial.dx) * 2.2;
      } else if (physics == 'fluid') {
        acceleration += Offset(math.sin(_time * 1.8 + current.dy * .018) * 5, 0);
      }
      p.position = current + velocity + acceleration * (dt * dt);
      if (physics == 'particles' || physics == 'knowledgeGraph') {
        p.position += (center - p.position) * (dt * dt * .34);
      }
    }

    for (final constraint in _constraints) {
      constraint.lambda = 0;
    }
    for (var iteration = 0; iteration < 6; iteration++) {
      for (final constraint in _constraints) {
        final a = _particles[constraint.a];
        final b = _particles[constraint.b];
        final delta = a.position - b.position;
        final distance = delta.distance;
        if (distance < 1e-5) continue;
        final alpha = constraint.compliance / (dt * dt);
        final weight = a.inverseMass + b.inverseMass;
        if (weight == 0) continue;
        final deltaLambda =
            (-(distance - constraint.restLength) - alpha * constraint.lambda) /
                (weight + alpha);
        constraint.lambda += deltaLambda;
        final correction = delta / distance * deltaLambda;
        a.position += correction * a.inverseMass;
        b.position -= correction * b.inverseMass;
      }
    }

    const margin = 12.0;
    for (final p in _particles) {
      if (p.inverseMass == 0) continue;
      p.position = Offset(
        p.position.dx.clamp(margin, math.max(margin, _size.width - margin)).toDouble(),
        p.position.dy.clamp(margin, math.max(margin, _size.height - margin)).toDouble(),
      );
    }
    notifyListeners();
  }
}

class _Particle {
  _Particle(this.position, {this.inverseMass = 1})
      : previous = position, phase = position.dx * .013 + position.dy * .017;
  Offset position;
  Offset previous;
  final double phase;
  final double inverseMass;
}
class _DistanceConstraint {
  _DistanceConstraint(this.a, this.b, this.restLength, this.compliance);
  final int a, b;
  final double restLength, compliance;
  double lambda = 0;
}
