import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lottie/lottie.dart';

import 'luma_template_catalog.dart';
import 'luma_jolt_physics_overlay.dart';
import 'luma_soft_body_overlay.dart';
import 'luma_gpu_scene_view.dart';
import 'luma_template_stage.dart';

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

LumaMotionProfile _motionProfileFor(
  LumaScreenExperience widget,
  String? resolvedTemplateId,
  LumaQualityTier? qualityOverride,
) {
  final templateId = resolvedTemplateId ??
      widget.templateId ??
      LumaTemplateCatalog.defaultTemplateIdForScreen(widget.screenId);
  final template = templateId == null
      ? null
      : LumaTemplateCatalog.byId[templateId];

  final preset = widget.preset ??
      (template == null
          ? LumaMotionPreset.knowledge
          : template.interaction == LumaInteractionProfile.conversation
              ? LumaMotionPreset.conversation
              : template.renderer == LumaRenderer.lumaGl ||
                      template.physics == LumaPhysicsProfile.particles ||
                      template.physics == LumaPhysicsProfile.orbital ||
                      template.physics == LumaPhysicsProfile.fluid
                  ? LumaMotionPreset.cosmos
                  : template.motionRenderer == LumaRenderer.lottie ||
                          template.interaction ==
                              LumaInteractionProfile.adaptiveCards
                      ? LumaMotionPreset.tool
                      : LumaMotionPreset.knowledge);

  final base = LumaMotionProfile.forPreset(preset);
  if (template == null) return base;

  final interactionOffset = switch (template.interaction) {
    LumaInteractionProfile.tapReveal => const Offset(0, .035),
    LumaInteractionProfile.longPressPin => const Offset(0, .015),
    LumaInteractionProfile.dragExplore => const Offset(.035, .045),
    LumaInteractionProfile.orbitSelect => const Offset(.025, .055),
    LumaInteractionProfile.letterCalculate => const Offset(0, .018),
    LumaInteractionProfile.knowledgeExpand => const Offset(.018, .035),
    LumaInteractionProfile.rippleOnTouch => const Offset(0, .06),
    LumaInteractionProfile.commandActivate => const Offset(0, .012),
    LumaInteractionProfile.conversation => const Offset(0, .025),
    LumaInteractionProfile.adaptiveCards => const Offset(0, .02),
  };
  final durationFactor = switch (qualityOverride ?? template.quality) {
    LumaQualityTier.high => 1.0,
    LumaQualityTier.balanced => 1.08,
    LumaQualityTier.low => .92,
    LumaQualityTier.powerSave => .55,
  };

  return LumaMotionProfile(
    duration: Duration(
      milliseconds: (base.duration.inMilliseconds * durationFactor).round(),
    ),
    beginOffset: interactionOffset,
    beginScale: base.beginScale,
  );
}

/// One consistent entrance language, with a profile selected by each screen.
/// Pass [enabled] only when the route/tab is visible. Never use this wrapper
/// around the primary Mushaf, QCF reader, Quran indexes, or Quran page views.
class LumaScreenExperience extends StatefulWidget {
  const LumaScreenExperience({
    required this.child,
    this.preset,
    this.screenId,
    this.templateId,
    this.enabled = true,
    this.showDisplayToggle = true,
    this.lumaContent,
    super.key,
  });

  /// The original route is retained offstage while LUMA owns the visible canvas.
  final Widget child;
  /// Optional data-driven content composed specifically for the selected LUMA template.
  final Widget? lumaContent;
  final LumaMotionPreset? preset;
  final String? screenId;
  final String? templateId;
  final bool enabled;
  final bool showDisplayToggle;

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
  LumaQualityTier? _activeQuality;
  bool _reduceMotion = false;
  final Object _controllerOwner = Object();

  @override
  void initState() {
    super.initState();
    _lumaController = Provider.of<LumaController?>(context, listen: false);
    _activeQuality = _lumaController?.quality;
    final profile = _motionProfileFor(widget, _resolvedTemplateId, _activeQuality);
    _controller = AnimationController(vsync: this, duration: profile.duration);
    _configureAnimations(profile);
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
    final routeIdentityChanged =
        oldWidget.preset != widget.preset ||
        oldWidget.screenId != widget.screenId ||
        oldWidget.templateId != widget.templateId;
    final activationMayHaveChanged =
        oldWidget.enabled != widget.enabled || routeIdentityChanged;

    if (!widget.enabled && oldWidget.enabled) {
      // Keep an inactive IndexedStack child fully laid out and visible to
      // semantics; it will replay when the tab is activated again.
      _controller.value = 1;
    }

    if (!activationMayHaveChanged) return;

    final previousTemplateId = _activeTemplateId;
    final previousQuality = _activeQuality;
    _syncTemplateController();
    final templateChanged = previousTemplateId != _activeTemplateId;
    final nextQuality = _lumaController?.quality;
    final qualityChanged = previousQuality != nextQuality;

    if (routeIdentityChanged || templateChanged || qualityChanged) {
      _activeQuality = nextQuality;
      final profile = _motionProfileFor(widget, _resolvedTemplateId, _activeQuality);
      _controller.duration = profile.duration;
      _configureAnimations(profile);
    }

    if (widget.enabled &&
        (!oldWidget.enabled || routeIdentityChanged || templateChanged || qualityChanged)) {
      if (_reduceMotion) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.of(context).disableAnimations;
    if (_reduceMotion) {
      _controller.stop();
      _controller.value = 1;
    } else if (widget.enabled && _controller.value == 0) {
      _controller.forward();
    }
    // Listen for restored or newly selected per-screen templates. Registration
    // updates are silent here, so this inherited-widget callback cannot cause
    // a provider notification while descendants are building.
    Provider.of<LumaController?>(context);
    final previousTemplateId = _activeTemplateId;
    final previousQuality = _activeQuality;
    _syncTemplateController();
    final nextQuality = _lumaController?.quality;
    if (_activeTemplateId != previousTemplateId || nextQuality != previousQuality) {
      _activeQuality = nextQuality;
      final profile = _motionProfileFor(widget, _resolvedTemplateId, _activeQuality);
      _controller.duration = profile.duration;
      _configureAnimations(profile);
      if (widget.enabled && !_reduceMotion) {
        _controller.forward(from: 0);
      } else if (_reduceMotion) {
        _controller.value = 1;
      }
    }
  }

  String? get _resolvedTemplateId =>
      widget.templateId ??
      _lumaController?.templateForScreen(widget.screenId) ??
      LumaTemplateCatalog.defaultTemplateIdForScreen(widget.screenId);

  bool get _lumaModeEnabled =>
      widget.showDisplayToggle &&
      widget.screenId != null &&
      (_lumaController?.isLumaEnabledForScreen(widget.screenId) ?? false);

  void _syncTemplateController() {
    final nextController =
        Provider.of<LumaController?>(context, listen: false);
    final nextTemplateId = widget.templateId ??
        nextController?.templateForScreen(widget.screenId) ??
        LumaTemplateCatalog.defaultTemplateIdForScreen(widget.screenId);
    final previousController = _lumaController;
    final previousTemplateId = _activeTemplateId;

    if (previousController == nextController &&
        previousTemplateId == nextTemplateId) {
      if (nextController != null && nextTemplateId != null) {
        nextController.setVisible(
          widget.enabled && _lumaModeEnabled,
          owner: _controllerOwner,
          notify: false,
        );
      }
      return;
    }

    if (previousController != null && previousTemplateId != null) {
      previousController.deactivate(owner: _controllerOwner, notify: false);
    }

    _lumaController = nextController;
    _activeTemplateId = null;

    if (widget.enabled &&
        _lumaModeEnabled &&
        nextController != null &&
        nextTemplateId != null) {
      nextController.activate(nextTemplateId, owner: _controllerOwner, notify: false);
      _activeTemplateId = nextTemplateId;
    }
  }

  @override
  void dispose() {
    _lumaController?.deactivate(owner: _controllerOwner, notify: false);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final templateId = _resolvedTemplateId;
    final template = templateId == null
        ? null
        : LumaTemplateCatalog.byId[templateId];
    final lumaVisible = widget.enabled && _lumaModeEnabled && template != null;
    final quality = _activeQuality ?? template?.quality ?? LumaQualityTier.balanced;
    final accent = Theme.of(context).colorScheme.secondary;

    Widget surface = widget.child;
    if (lumaVisible) {
      final stage = LumaTemplateStage(
        template: template,
        quality: quality,
        content: widget.lumaContent,
      );
      surface = Stack(
        fit: StackFit.expand,
        children: [
          // Keep the original screen state alive, but remove every fixed pixel
          // and hit target from the visible presentation while LUMA is active.
          Offstage(offstage: true, child: widget.child),
          Positioned.fill(
            child: template.physics == LumaPhysicsProfile.none
                ? stage
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      stage,
                      Positioned.fill(
                        child: template.physics == LumaPhysicsProfile.fluid
                            ? LumaSoftBodyOverlay(
                                quality: quality,
                                accent: accent,
                                seed: template.id.hashCode,
                              )
                            : LumaJoltPhysicsOverlay(
                                physics: template.physics,
                                quality: quality,
                                accent: accent,
                                seed: template.id.hashCode,
                              ),
                      ),
                    ],
                  ),
          ),
          Positioned.fill(
            child: _LumaTouchFeedback(
              profile: template.interaction,
              accent: accent,
              child: const SizedBox.expand(),
            ),
          ),
        ],
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: surface),
        if (widget.showDisplayToggle && widget.screenId != null)
          Positioned(
            left: 14,
            bottom: 18,
            child: SafeArea(
              child: Material(
                color: const Color(0xE619263A),
                shape: const StadiumBorder(),
                elevation: 8,
                child: IconButton(
                  tooltip: lumaVisible
                      ? 'العودة إلى العرض الثابت'
                      : 'تفعيل عرض LUMA',
                  onPressed: () => _lumaController?.toggleDisplayMode(
                    widget.screenId!,
                  ),
                  color: Colors.white,
                  icon: Icon(
                    lumaVisible
                        ? Icons.close_fullscreen_rounded
                        : Icons.auto_awesome_rounded,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Adds a non-blocking response to real pointer input while leaving the
/// underlying screen's gestures, buttons and semantics in control.
String _gpuSceneFor(LumaPhysicsProfile physics) => switch (physics) {
      LumaPhysicsProfile.knowledgeGraph => 'knowledge-network',
      LumaPhysicsProfile.fluid => 'liquid-surface',
      LumaPhysicsProfile.none ||
      LumaPhysicsProfile.particles ||
      LumaPhysicsProfile.orbital => 'particle-space',
    };

class _LumaTouchFeedback extends StatefulWidget {
  const _LumaTouchFeedback({
    required this.profile,
    required this.accent,
    required this.child,
  });

  final LumaInteractionProfile profile;
  final Color accent;
  final Widget child;

  @override
  State<_LumaTouchFeedback> createState() => _LumaTouchFeedbackState();
}

class _LumaTouchFeedbackState extends State<_LumaTouchFeedback>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  Offset? _origin;
  final List<Offset> _trail = <Offset>[];

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
  }

  void _onDown(PointerDownEvent event) {
    _origin = event.localPosition;
    _trail
      ..clear()
      ..add(event.localPosition);
    _pulse.forward(from: 0);
  }

  void _onMove(PointerMoveEvent event) {
    if (_origin == null) return;
    _trail.add(event.localPosition);
    if (_trail.length > 24) _trail.removeAt(0);
    if (_pulse.isCompleted) _pulse.forward(from: 0);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: _onDown,
            onPointerMove: _onMove,
            onPointerUp: (_) => _origin = null,
            onPointerCancel: (_) => _origin = null,
            child: widget.child,
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _LumaTouchPainter(
                  animation: _pulse,
                  origin: () => _origin,
                  trail: () => _trail,
                  profile: widget.profile,
                  accent: widget.accent,
                ),
                size: Size.infinite,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LumaTouchPainter extends CustomPainter {
  _LumaTouchPainter({
    required this.animation,
    required this.origin,
    required this.trail,
    required this.profile,
    required this.accent,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final Offset? Function() origin;
  final List<Offset> Function() trail;
  final LumaInteractionProfile profile;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final point = origin();
    if (point == null) return;
    final progress = Curves.easeOutCubic.transform(animation.value);
    final opacity = (1 - progress) * .30;
    final paint = Paint()
      ..color = accent.withOpacity(opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    if (profile == LumaInteractionProfile.dragExplore) {
      final points = trail();
      if (points.length > 1) {
        final path = Path()..moveTo(points.first.dx, points.first.dy);
        for (final item in points.skip(1)) {
          path.lineTo(item.dx, item.dy);
        }
        canvas.drawPath(path, paint..strokeWidth = 2.0);
      }
    }

    final radius = 10 + progress * 62;
    canvas.drawCircle(point, radius, paint);
    if (profile == LumaInteractionProfile.orbitSelect ||
        profile == LumaInteractionProfile.knowledgeExpand) {
      canvas.drawOval(
        Rect.fromCenter(
          center: point,
          width: radius * 2.25,
          height: radius * 1.15,
        ),
        paint,
      );
      for (var i = 0; i < 4; i++) {
        final angle = i * math.pi / 2 + progress * math.pi;
        final node = point +
            Offset(math.cos(angle), math.sin(angle)) * radius * .72;
        canvas.drawCircle(node, 2.2, paint..style = PaintingStyle.fill);
        paint.style = PaintingStyle.stroke;
      }
    } else if (profile == LumaInteractionProfile.letterCalculate) {
      canvas.drawCircle(point, radius * .55, paint);
      canvas.drawLine(
        point + Offset(-radius * .8, 0),
        point + Offset(radius * .8, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LumaTouchPainter oldDelegate) =>
      oldDelegate.animation != animation ||
      oldDelegate.profile != profile ||
      oldDelegate.accent != accent;
}
