import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'luma_template_catalog.dart';

/// Shared motion runtime for non-Mushaf screens in Mudabbir.
///
/// Quran/Mushaf widgets are deliberately not wrapped by this runtime. Their
/// typography, QCF page geometry, verse positions and page transitions remain
/// owned by the Quran reader.
enum LumaMotionPreset {
  knowledge,
  cosmos,
  tool,
  conversation,
}

class LumaMotionProfile {
  const LumaMotionProfile({
    required this.duration,
    required this.beginOffset,
    required this.beginScale,
  });

  final Duration duration;
  final Offset beginOffset;
  final double beginScale;

  static const knowledge = LumaMotionProfile(
    duration: Duration(milliseconds: 520),
    beginOffset: Offset(0, .035),
    beginScale: .992,
  );
  static const cosmos = LumaMotionProfile(
    duration: Duration(milliseconds: 760),
    beginOffset: Offset(0, .055),
    beginScale: .985,
  );
  static const tool = LumaMotionProfile(
    duration: Duration(milliseconds: 360),
    beginOffset: Offset(0, .02),
    beginScale: .996,
  );
  static const conversation = LumaMotionProfile(
    duration: Duration(milliseconds: 420),
    beginOffset: Offset(0, .025),
    beginScale: .994,
  );

  static LumaMotionProfile forPreset(LumaMotionPreset preset) =>
      switch (preset) {
        LumaMotionPreset.knowledge => knowledge,
        LumaMotionPreset.cosmos => cosmos,
        LumaMotionPreset.tool => tool,
        LumaMotionPreset.conversation => conversation,
      };
}

/// One consistent entrance language, with a profile selected by each screen.
/// Pass [enabled] only when the route/tab is visible. Never use this wrapper
/// around the primary Mushaf, QCF reader, Quran indexes, or Quran page views.
class LumaScreenExperience extends StatefulWidget {
  const LumaScreenExperience({
    required this.child,
    this.preset = LumaMotionPreset.knowledge,
    this.screenId,
    this.templateId,
    this.enabled = true,
    super.key,
  });

  final Widget child;
  final LumaMotionPreset preset;
  final String? screenId;
  final String? templateId;
  final bool enabled;

  @override
  State<LumaScreenExperience> createState() => _LumaScreenExperienceState();
}

class _LumaScreenExperienceState extends State<LumaScreenExperience>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<double> _scale;
  late Animation<Offset> _position;
  LumaController? _lumaController;
  String? _activeTemplateId;

  @override
  void initState() {
    super.initState();
    final profile = LumaMotionProfile.forPreset(widget.preset);
    _controller = AnimationController(vsync: this, duration: profile.duration);
    _configureAnimations(profile);
    if (widget.enabled) _controller.forward();
    _syncTemplateController();
  }

  void _configureAnimations(LumaMotionProfile profile) {
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = Tween<double>(begin: 0, end: 1).animate(curve);
    _scale = Tween<double>(begin: profile.beginScale, end: 1).animate(curve);
    _position = Tween<Offset>(
      begin: profile.beginOffset,
      end: Offset.zero,
    ).animate(curve);
  }

  @override
  void didUpdateWidget(covariant LumaScreenExperience oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preset != widget.preset) {
      final profile = LumaMotionProfile.forPreset(widget.preset);
      _controller.duration = profile.duration;
      _configureAnimations(profile);
    }
    if (widget.enabled &&
        (!oldWidget.enabled || oldWidget.preset != widget.preset)) {
      _controller.forward(from: 0);
    }
    if (!widget.enabled && oldWidget.enabled) {
      // Keep an inactive IndexedStack child fully laid out and visible to
      // semantics; it will replay when the tab is activated again.
      _controller.value = 1;
    }
    if (oldWidget.enabled != widget.enabled ||
        oldWidget.screenId != widget.screenId ||
        oldWidget.templateId != widget.templateId) {
      _syncTemplateController();
    }
  }

  String? get _resolvedTemplateId =>
      widget.templateId ??
      LumaTemplateCatalog.defaultTemplateIdForScreen(widget.screenId);

  void _syncTemplateController() {
    final nextController =
        Provider.maybeOf<LumaController>(context, listen: false);
    final nextTemplateId = _resolvedTemplateId;

    if (_lumaController != null &&
        (_lumaController != nextController ||
            _activeTemplateId != nextTemplateId ||
            !widget.enabled)) {
      if (_lumaController!.activeTemplateId == _activeTemplateId &&
          _activeTemplateId != null) {
        if (!widget.enabled && _activeTemplateId == nextTemplateId) {
          _lumaController!.setVisible(false);
        } else {
          _lumaController!.deactivate();
        }
      }
      _activeTemplateId = null;
    }

    _lumaController = nextController;
    if (widget.enabled &&
        nextController != null &&
        nextTemplateId != null) {
      if (nextController.activeTemplateId != nextTemplateId ||
          !nextController.sceneVisible) {
        nextController.activate(nextTemplateId);
      }
      _activeTemplateId = nextTemplateId;
    }
  }

  @override
  void dispose() {
    if (_lumaController?.activeTemplateId == _activeTemplateId &&
        _activeTemplateId != null) {
      _lumaController!.deactivate();
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Respect the OS accessibility preference without changing the screen's
    // layout, semantics, hit testing, or content.
    if (!widget.enabled || MediaQuery.of(context).disableAnimations) {
      return widget.child;
    }

    return RepaintBoundary(
      child: FadeTransition(
        opacity: _opacity,
        child: SlideTransition(
          position: _position,
          child: ScaleTransition(
            scale: _scale,
            alignment: Alignment.center,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
