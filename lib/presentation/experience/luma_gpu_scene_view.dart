import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'luma_template_catalog.dart';

/// Hosts the locally bundled luma.gl renderer in an isolated WebView surface.
///
/// Flutter remains responsible for navigation, text, accessibility and domain
/// state. The WebView is only the GPU scene canvas and is removed when hidden.
class LumaGpuSceneView extends StatefulWidget {
  const LumaGpuSceneView({
    required this.sceneId,
    required this.fallback,
    this.quality = LumaQualityTier.balanced,
    this.enabled = true,
    this.onEvent,
    super.key,
  });

  final String sceneId;
  final Widget fallback;
  final LumaQualityTier quality;
  final bool enabled;
  final ValueChanged<Map<String, dynamic>>? onEvent;

  @override
  State<LumaGpuSceneView> createState() => _LumaGpuSceneViewState();
}

class _LumaGpuSceneViewState extends State<LumaGpuSceneView> {
  WebViewController? _webViewController;
  bool _failed = false;
  bool _loading = false;
  bool _ready = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    if (widget.enabled) _createWebView();
  }

  @override
  void didUpdateWidget(covariant LumaGpuSceneView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) {
      _generation++;
      if (widget.enabled) {
        _failed = false;
        _ready = false;
        _loading = false;
        _createWebView();
      } else {
        _webViewController = null;
        _ready = false;
        _loading = false;
      }
      return;
    }
    if (widget.enabled && _webViewController != null) {
      if (oldWidget.sceneId != widget.sceneId) {
        _runSceneCommand('setScene', widget.sceneId);
      }
      if (oldWidget.quality != widget.quality) {
        _runSceneCommand('setQuality', _qualityName(widget.quality));
      }
    }
  }

  String _qualityName(LumaQualityTier quality) => switch (quality) {
        LumaQualityTier.high => 'high',
        LumaQualityTier.balanced => 'balanced',
        LumaQualityTier.low => 'low',
        LumaQualityTier.powerSave => 'powerSave',
      };

  Future<void> _createWebView() async {
    if (_loading || !mounted) return;
    _loading = true;
    final generation = ++_generation;
    final controller = WebViewController();
    try {
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      if (!_isCurrentGeneration(generation)) return;
      await controller.addJavaScriptChannel(
        'MudabbirLuma',
        onMessageReceived: (message) {
          if (!_isCurrentGeneration(generation)) return;
          try {
            final decoded = jsonDecode(message.message);
            if (decoded is Map<String, dynamic>) {
              widget.onEvent?.call(decoded);
              if (decoded['type'] == 'gpu_ready' && mounted) {
                setState(() => _ready = true);
              } else if (decoded['type'] == 'gpu_error' && mounted) {
                setState(() {
                  _failed = true;
                  _ready = false;
                });
              }
            }
          } catch (_) {
            widget.onEvent?.call({'type': 'bridge_parse_error'});
          }
        },
      );
      if (!_isCurrentGeneration(generation)) return;
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (!_isCurrentGeneration(generation)) return;
            _runSceneCommand('setScene', widget.sceneId);
            _runSceneCommand('setQuality', _qualityName(widget.quality));
          },
          onWebResourceError: (error) {
            if (!_isCurrentGeneration(generation)) return;
            widget.onEvent?.call({
              'type': 'gpu_error',
              'message': error.description,
            });
            if (mounted) setState(() {
              _failed = true;
              _ready = false;
            });
          },
        ),
      );
      if (!_isCurrentGeneration(generation)) return;
      setState(() {
        _webViewController = controller;
        _failed = false;
        _ready = false;
      });
      await controller.loadFlutterAsset('assets/luma_scene/index.html');
      if (!_isCurrentGeneration(generation)) return;
    } catch (error) {
      if (!_isCurrentGeneration(generation)) return;
      widget.onEvent?.call({'type': 'webview_error', 'message': '$error'});
      setState(() {
        _failed = true;
        _ready = false;
      });
    } finally {
      if (generation == _generation) _loading = false;
    }
  }

  bool _isCurrentGeneration(int generation) =>
      mounted && widget.enabled && generation == _generation;

  Future<void> _runSceneCommand(String method, String value) async {
    final controller = _webViewController;
    if (controller == null) return;
    final encoded = jsonEncode(value);
    try {
      await controller.runJavaScript('window.LumaScene?.$method($encoded);');
    } catch (error) {
      widget.onEvent?.call({'type': 'bridge_command_error', 'message': '$error'});
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _webViewController;
    if (!widget.enabled || _failed || !_ready || controller == null) {
      return widget.fallback;
    }
    return RepaintBoundary(
      child: WebViewWidget(controller: controller),
    );
  }
}
