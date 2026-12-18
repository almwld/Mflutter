import 'package:flutter/material.dart';

/// Shared motion runtime for non-Mushaf screens in Mudabbir.
///
/// LUMA templates are opaque, complete screen layouts. This runtime animates
/// their position and scale only; it must never fade a template to transparency.
/// Quran/Mushaf widgets remain owned by the Quran reader.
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

/// Applies LUMA motion to a complete, opaque template without changing its
/// content, opacity, layout, semantics, or hit testing.
class LumaScreenExperience extends StatefulWidget {
  const LumaScreenExperience({
    required this.child,
    this.preset = LumaMotionPreset.knowledge,
    this.screenId,
    this.enabled = true,
    super.key,
  });

  final Widget child;
  final LumaMotionPreset preset;
  final String? screenId;
  final bool enabled;

  @override
  State<LumaScreenExperience> createState() => _LumaScreenExperienceState();
}

class _LumaScreenExperienceState extends State<LumaScreenExperience>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _scale;
  late Animation<Offset> _position;

  @override
  void initState() {
    super.initState();
    final profile = LumaMotionProfile.forPreset(widget.preset);
    _controller = AnimationController(vsync: this, duration: profile.duration);
    _configureAnimations(profile);
    if (widget.enabled) _controller.forward();
  }

  void _configureAnimations(LumaMotionProfile profile) {
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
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
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || MediaQuery.of(context).disableAnimations) {
      return widget.child;
    }

    return RepaintBoundary(
      child: SlideTransition(
        position: _position,
        child: ScaleTransition(
          scale: _scale,
          alignment: Alignment.center,
          child: widget.child,
        ),
      ),
    );
  }
}
