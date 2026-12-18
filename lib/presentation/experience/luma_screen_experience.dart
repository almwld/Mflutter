import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'luma_template_catalog.dart';
import 'luma_jolt_physics_overlay.dart';
import 'luma_soft_body_overlay.dart';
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

/// Owns the Fixed/LUMA display switch for one supported screen.
/// Pass [enabled] only when the route/tab is visible. Keep canonical Mushaf and
/// Quran reader surfaces outside this replacement wrapper.
class LumaScreenExperience extends StatefulWidget {
  const LumaScreenExperience({
    required this.child,
    this.preset,
    this.screenId,
    this.templateId,
    this.enabled = true,
    this.showDisplayToggle = true,
    this.lumaContent,
    this.lumaContentBuilder,
    super.key,
  });

  /// The original route is retained offstage while LUMA owns the visible canvas.
  final Widget child;
  /// Optional data-driven content composed specifically for the selected LUMA template.
  final Widget? lumaContent;
  final WidgetBuilder? lumaContentBuilder;
  final LumaMotionPreset? preset;
  final String? screenId;
  final String? templateId;
  final bool enabled;
  final bool showDisplayToggle;

  @override
  State<LumaScreenExperience> createState() => _LumaScreenExperienceState();
}

class _LumaScreenExperienceState extends State<LumaScreenExperience> {
  LumaController? _lumaController;
  String? _activeTemplateId;
  LumaQualityTier? _activeQuality;
  final Object _controllerOwner = Object();

  @override
  void initState() {
    super.initState();
    _syncTemplateController();
  }

  @override
  void didUpdateWidget(covariant LumaScreenExperience oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTemplateController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Subscribe to per-screen display-mode and template-selection changes.
    Provider.of<LumaController?>(context);
    _syncTemplateController();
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
    final nextModeEnabled = widget.showDisplayToggle &&
        widget.screenId != null &&
        (nextController?.isLumaEnabledForScreen(widget.screenId) ?? false);
    final previousController = _lumaController;
    final previousTemplateId = _activeTemplateId;

    _activeQuality = nextController?.quality;
    if (previousController == nextController &&
        previousTemplateId == nextTemplateId) {
      if (nextController != null && nextTemplateId != null) {
        nextController.setVisible(
          widget.enabled && nextModeEnabled,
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
        nextModeEnabled &&
        nextController != null &&
        nextTemplateId != null) {
      nextController.activate(nextTemplateId, owner: _controllerOwner, notify: false);
      _activeTemplateId = nextTemplateId;
    }
  }

  @override
  void dispose() {
    _lumaController?.deactivate(owner: _controllerOwner, notify: false);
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
        template: template!,
        quality: quality,
        content: widget.lumaContentBuilder?.call(context) ?? widget.lumaContent,
      );
      surface = Stack(
        fit: StackFit.expand,
        children: [
          // Keep the original screen state alive, but remove every fixed pixel
          // and hit target from the visible presentation while LUMA is active.
          TickerMode(
            enabled: false,
            child: ExcludeFocus(
              child: Offstage(offstage: true, child: widget.child),
            ),
          ),
          Positioned.fill(
            child: _LumaTouchFeedback(
              profile: template!.interaction,
              accent: accent,
              child: stage,
            ),
          ),
          if (template!.physics != LumaPhysicsProfile.none)
            Positioned.fill(
              child: IgnorePointer(
                child: template!.physics == LumaPhysicsProfile.fluid
                    ? LumaSoftBodyOverlay(
                        quality: quality,
                        accent: accent,
                        seed: template!.id.hashCode,
                      )
                    : LumaJoltPhysicsOverlay(
                        physics: template!.physics,
                        quality: quality,
                        accent: accent,
                        seed: template!.id.hashCode,
                      ),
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
                  onPressed: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    _lumaController?.toggleDisplayMode(widget.screenId!);
                  },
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
