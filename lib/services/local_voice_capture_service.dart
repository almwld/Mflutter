import 'dart:async';

import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

/// Android-only local microphone capture for the offline Whisper pipeline.
/// The returned WAV is 16 kHz, mono, PCM16 and remains in app cache.
class LocalVoiceCaptureService {
  LocalVoiceCaptureService._();
  static final LocalVoiceCaptureService instance = LocalVoiceCaptureService._();

  static const MethodChannel _methods = MethodChannel('mudabbir/voice_capture');
  static const EventChannel _events = EventChannel('mudabbir/voice_activity');

  Stream<Map<String, Object?>>? _activity;
  bool _capturing = false;

  bool get isCapturing => _capturing;

  Stream<Map<String, Object?>> get activity {
    return _activity ??= _events.receiveBroadcastStream().map((event) {
      if (event is Map) return Map<String, Object?>.from(event);
      return <String, Object?>{};
    }).asBroadcastStream();
  }

  Future<Map<String, Object?>> capabilities() async {
    final result = await _methods.invokeMapMethod<String, Object?>('capabilities');
    return result ?? const <String, Object?>{};
  }

  Future<String> start() async {
    if (_capturing) {
      throw StateError('تسجيل الصوت قيد التشغيل بالفعل.');
    }
    final permission = await Permission.microphone.request();
    if (!permission.isGranted) {
      throw StateError(permission.isPermanentlyDenied
          ? 'إذن الميكروفون مرفوض نهائياً؛ فعّله من إعدادات التطبيق.'
          : 'يلزم السماح باستخدام الميكروفون.');
    }
    final path = await _methods.invokeMethod<String>('start');
    if (path == null || path.isEmpty) {
      throw StateError('تعذر بدء تسجيل الصوت.');
    }
    _capturing = true;
    return path;
  }

  /// Stops capture and returns the normalized WAV path for local ASR.
  Future<String?> stop() async {
    if (!_capturing) return null;
    final path = await _methods.invokeMethod<String>('stop');
    _capturing = false;
    return path;
  }

  Future<void> cancel() async {
    if (!_capturing) return;
    try {
      await _methods.invokeMethod<bool>('cancel');
    } finally {
      _capturing = false;
    }
  }
}
