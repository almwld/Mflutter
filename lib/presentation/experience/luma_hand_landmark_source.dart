import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:hand_landmarker/hand_landmarker.dart';

import 'luma_hand_input_adapter.dart';
import 'luma_soft_body_world.dart';

/// Feeds MediaPipe's native, asynchronous 21-point hand results into LUMA.
///
/// This source deliberately does not create or own a camera. The active AR or
/// camera session forwards its CameraImage frames here, avoiding a competing
/// camera session and allowing a future ARCore provider to share the pipeline.
class LumaHandLandmarkSource {
  LumaHandLandmarkSource({
    required LumaSoftBodyWorld world,
    this.onError,
    this.mirrorHorizontally = true,
    this.minHandDetectionConfidence = .65,
  }) : _adapter = LumaHandInputAdapter(
          world: world,
          mirrorHorizontally: mirrorHorizontally,
        ) {
    if (!minHandDetectionConfidence.isFinite ||
        minHandDetectionConfidence <= 0 ||
        minHandDetectionConfidence > 1) {
      throw ArgumentError.value(
        minHandDetectionConfidence,
        'minHandDetectionConfidence',
      );
    }
  }

  final void Function(Object error)? onError;
  final bool mirrorHorizontally;
  final double minHandDetectionConfidence;
  final LumaHandInputAdapter _adapter;
  final Stopwatch _clock = Stopwatch();

  HandLandmarkerPlugin? _landmarker;
  StreamSubscription<List<Hand>>? _subscription;
  Size _viewport = Size.zero;
  double? _imageAspectRatio;
  double? _depthMeters;
  bool _disposed = false;
  // LIVE_STREAM inference is asynchronous. Keep at most one submitted frame
  // outstanding so a slow device drops stale camera frames instead of
  // building latency behind the user's current hand position.
  bool _inferencePending = false;

  bool get isReady => !_disposed && _landmarker != null;
  bool get isGrabbing => _adapter.isGrabbing;

  /// Initializes MediaPipe once. CPU is the compatibility default for devices
  /// whose GPU delegate is unavailable; set [preferGpu] on supported devices.
  Future<void> initialize({bool preferGpu = false}) async {
    if (_disposed) throw StateError('Hand landmark source is disposed.');
    if (_landmarker != null) return;

    final landmarker = HandLandmarkerPlugin.create(
      numHands: 1,
      minHandDetectionConfidence: minHandDetectionConfidence,
      delegate: preferGpu
          ? HandLandmarkerDelegate.gpu
          : HandLandmarkerDelegate.cpu,
    );
    _landmarker = landmarker;
    _clock.start();
    _subscription = landmarker.landmarkStream.listen(
      _onLandmarks,
      onError: (Object error, StackTrace stackTrace) {
        _inferencePending = false;
        _adapter.updateLandmarks(
          landmarks: const <Offset>[],
          viewport: _viewport,
          timestampSeconds: _clock.elapsedMicroseconds / 1000000,
          imageAspectRatio: _imageAspectRatio ?? 1,
        );
        onError?.call(error);
      },
    );
  }

  /// Called by the owner of the existing camera/AR session for each frame.
  ///
  /// [depthMeters] must be a calibrated metric depth offset, not MediaPipe's
  /// relative landmark Z. When unavailable, the adapter remains 2D.
  void processCameraFrame(
    CameraImage image, {
    required int sensorOrientation,
    required Size viewport,
    double? depthMeters,
  }) {
    final landmarker = _landmarker;
    if (_disposed || landmarker == null || viewport.isEmpty || _inferencePending) {
      return;
    }
    if (image.width <= 0 ||
        image.height <= 0 ||
        (depthMeters != null && !depthMeters.isFinite)) {
      _loseTracking();
      return;
    }

    _viewport = viewport;
    _depthMeters = depthMeters;
    final rotated = sensorOrientation.abs() % 180 == 90;
    _imageAspectRatio = rotated
        ? image.height / image.width
        : image.width / image.height;

    try {
      // Native LIVE_STREAM inference is asynchronous; camera capture stays
      // owned by the caller and is never opened or restarted here. Do not
      // enqueue another frame until this one produces a landmark result.
      _inferencePending = true;
      landmarker.processFrame(image, sensorOrientation);
    } catch (error) {
      _inferencePending = false;
      _loseTracking();
      onError?.call(error);
    }
  }

  void _onLandmarks(List<Hand> hands) {
    _inferencePending = false;
    if (_disposed) return;
    final aspectRatio = _imageAspectRatio;
    if (_viewport.isEmpty || aspectRatio == null) {
      _loseTracking();
      return;
    }
    if (hands.isEmpty || hands.first.landmarks.length < 21) {
      _loseTracking();
      return;
    }

    final points = hands.first.landmarks
        .take(21)
        .map((landmark) => Offset(landmark.x, landmark.y))
        .toList(growable: false);
    _adapter.updateLandmarks(
      landmarks: points,
      viewport: _viewport,
      timestampSeconds: _clock.elapsedMicroseconds / 1000000,
      imageAspectRatio: aspectRatio,
      depthMeters: _depthMeters,
    );
  }

  void _loseTracking() {
    _adapter.updateLandmarks(
      landmarks: const <Offset>[],
      viewport: _viewport,
      timestampSeconds: _clock.elapsedMicroseconds / 1000000,
      imageAspectRatio: _imageAspectRatio ?? 1,
    );
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _subscription?.cancel();
    _subscription = null;
    _landmarker?.dispose();
    _landmarker = null;
    _adapter.dispose();
    _clock.stop();
  }
}
