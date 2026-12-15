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
    final count = particleCount.clamp(8, 28).toInt();
    final random = math.Random(seed);
    final center = Offset(size.width * .5, size.height * .48);
    final radius = math.min(size.width, size.height) * .19;
    for (var i = 0; i < count; i++) {
      final angle = i / count * math.pi * 2;
      final wobble = .78 + random.nextDouble() * .34;
      _particles.add(_Particle(center + Offset(
        math.cos(angle) * radius * wobble, math.sin(angle) * radius * wobble)));
    }
    for (var i = 0; i < count; i++) {
      _addConstraint(i, (i + 1) % count, .0015);
      if (count > 10) _addConstraint(i, (i + 3) % count, .004);
      if (i % 3 == 0) _addConstraint(i, (i + count ~/ 2) % count, .008);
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
    const gravity = Offset(0, 7.5);
    final center = Offset(_size.width * .5, _size.height * .48);
    for (final p in _particles) {
      final current = p.position;
      final velocity = (current - p.previous) * .992;
      p.previous = current;
      final pulse = Offset(math.sin(_time * 1.25 + p.phase) * 2,
          math.cos(_time * .9 + p.phase) * 1.4);
      p.position = current + velocity + (gravity + pulse) * (dt * dt);
      p.position += (center - p.position) * (dt * dt * .34);
    }
    for (final c in _constraints) { c.lambda = 0; }
    for (var iteration = 0; iteration < 6; iteration++) {
      for (final c in _constraints) {
        final a = _particles[c.a], b = _particles[c.b];
        final delta = a.position - b.position;
        final distance = delta.distance;
        if (distance < 1e-5) continue;
        final alpha = c.compliance / (dt * dt);
        final deltaLambda = (-(distance - c.restLength) - alpha * c.lambda) / (2 + alpha);
        c.lambda += deltaLambda;
        final correction = delta / distance * deltaLambda;
        a.position += correction;
        b.position -= correction;
      }
    }
    const margin = 12.0;
    for (final p in _particles) {
      p.position = Offset(
        p.position.dx.clamp(margin, math.max(margin, _size.width - margin)).toDouble(),
        p.position.dy.clamp(margin, math.max(margin, _size.height - margin)).toDouble());
    }
    notifyListeners();
  }
}

class _Particle {
  _Particle(this.position)
      : previous = position, phase = position.dx * .013 + position.dy * .017;
  Offset position;
  Offset previous;
  final double phase;
}
class _DistanceConstraint {
  _DistanceConstraint(this.a, this.b, this.restLength, this.compliance);
  final int a, b;
  final double restLength, compliance;
  double lambda = 0;
}
