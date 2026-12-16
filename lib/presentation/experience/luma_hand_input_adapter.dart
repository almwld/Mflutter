import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'luma_soft_body_world.dart';

enum LumaHandPinchEvent { pressed, released, lost }

/// Converts normalized 21-point hand landmarks into direct XPBD membrane grabs.
///
/// The camera/MediaPipe producer owns capture and inference and feeds each
/// result to [updateLandmarks]. This adapter deliberately does not open a
/// camera, so it can share an AR camera session instead of competing with it.
class LumaHandInputAdapter {
  LumaHandInputAdapter({
    required this.world,
    this.closeThreshold = .30,
    this.releaseThreshold = .45,
    this.closeDwellSeconds = .07,
    this.releaseDwellSeconds = .06,
    this.mirrorHorizontally = true,
  }) : assert(closeThreshold < releaseThreshold);

  final LumaSoftBodyWorld world;
  final double closeThreshold;
  final double releaseThreshold;
  final double closeDwellSeconds;
  final double releaseDwellSeconds;
  final bool mirrorHorizontally;

  bool _armed = false;
  bool _pinched = false;
  bool _releasing = false;
  double? _candidateSince;
  bool _disposed = false;
  bool _grabStarted = false;

  bool get isGrabbing => _pinched;

  /// [landmarks] must contain MediaPipe's 21 normalized XYZ landmarks.
  /// [timestampSeconds] must be monotonic for the active camera session.
  /// [depthMeters] is an optional metric depth offset from the grab origin,
  /// supplied by a calibrated RGB-D/AR depth source (not MediaPipe's relative Z).
  void updateLandmarks({
    required List<Offset> landmarks,
    required Size viewport,
    required double timestampSeconds,
    required double imageAspectRatio,
    double? depthMeters,
  }) {
    if (_disposed) return;
    if (landmarks.length < 21 ||
        viewport.isEmpty ||
        !timestampSeconds.isFinite ||
        !imageAspectRatio.isFinite ||
        imageAspectRatio <= 0 ||
        (depthMeters != null && !depthMeters.isFinite)) {
      _loseTracking();
      return;
    }

    final ratio = _pinchRatio(landmarks, imageAspectRatio);
    if (ratio == null) {
      _loseTracking();
      return;
    }

    if (!_pinched) {
      if (ratio >= releaseThreshold) {
        _armed = true;
        _candidateSince = null;
      } else if (ratio <= closeThreshold && _armed) {
        _candidateSince ??= timestampSeconds;
        if (timestampSeconds - _candidateSince! >= closeDwellSeconds) {
          final point = _screenPoint(landmarks[8], viewport);
          _grabStarted = world.beginDrag(point);
          if (_grabStarted && depthMeters != null) {
            world.updateDrag(point, depthOffsetMeters: depthMeters);
          }
          _pinched = _grabStarted;
          _armed = false;
          _candidateSince = null;
          if (_grabStarted) {
            world.updateDrag(point, depthOffsetMeters: depthMeters ?? 0);
          }
        }
      } else {
        _candidateSince = null;
      }
      return;
    }

    final point = _screenPoint(landmarks[8], viewport);
    world.updateDrag(point, depthOffsetMeters: depthMeters ?? 0);

    if (!_releasing) {
      if (ratio >= releaseThreshold) {
        _releasing = true;
        _candidateSince = timestampSeconds;
      }
      return;
    }

    if (ratio < releaseThreshold) {
      _releasing = false;
      _candidateSince = null;
      return;
    }

    if (timestampSeconds - _candidateSince! >= releaseDwellSeconds) {
      if (_grabStarted) world.endDrag();
      _grabStarted = false;
      _pinched = false;
      _releasing = false;
      _armed = true;
      _candidateSince = null;
    }
  }

  Offset _screenPoint(Offset point, Size viewport) {
    final x = mirrorHorizontally ? 1 - point.dx : point.dx;
    return Offset(
      x.clamp(0.0, 1.0) * viewport.width,
      point.dy.clamp(0.0, 1.0) * viewport.height,
    );
  }

  double? _pinchRatio(List<Offset> points, double aspectRatio) {
    Offset corrected(Offset point) =>
        Offset(point.dx * aspectRatio, point.dy);
    final thumb = corrected(points[4]);
    final index = corrected(points[8]);
    final wrist = corrected(points[0]);
    final middleMcp = corrected(points[9]);
    final indexMcp = corrected(points[5]);
    final pinkyMcp = corrected(points[17]);
    final palm = (_distance(wrist, middleMcp) +
            _distance(indexMcp, pinkyMcp)) /
        2;
    if (!palm.isFinite || palm < 1e-6) return null;
    final ratio = _distance(thumb, index) / palm;
    return ratio.isFinite ? ratio : null;
  }

  double _distance(Offset a, Offset b) {
    final dx = a.dx - b.dx;
    final dy = a.dy - b.dy;
    return math.sqrt(dx * dx + dy * dy);
  }

  void _loseTracking() {
    if (_grabStarted) world.endDrag();
    _grabStarted = false;
    _armed = false;
    _pinched = false;
    _releasing = false;
    _candidateSince = null;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _loseTracking();
  }
}
