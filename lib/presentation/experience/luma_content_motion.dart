import 'package:flutter/material.dart';

/// Small, reusable motion primitives for the content inside a Luma screen.
///
/// These widgets animate interface elements, not video frames. Keep them out
/// of the primary Mushaf/QCF reading surface.
class LumaReveal extends StatefulWidget {
  const LumaReveal({
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 460),
    this.offset = const Offset(0, .035),
    this.scale = .985,
    this.enabled = true,
    super.key,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset offset;
  final double scale;
  final bool enabled;

  @override
  State<LumaReveal> createState() => _LumaRevealState();
}

class _LumaRevealState extends State<LumaReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<double> _scale;
  late Animation<Offset> _position;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _configureAnimations();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.of(context).disableAnimations;
    if (_reduceMotion) {
      _controller.stop();
      _controller.value = 1;
    } else if (widget.enabled && _controller.value == 0) {
      _play();
    }
  }

  void _configureAnimations() {
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = Tween<double>(begin: 0, end: 1).animate(curve);
    _scale = Tween<double>(begin: widget.scale, end: 1).animate(curve);
    _position = Tween<Offset>(begin: widget.offset, end: Offset.zero)
        .animate(curve);
  }

  Future<void> _play() async {
    if (_reduceMotion || !widget.enabled) return;
    if (widget.delay > Duration.zero) {
      await Future<void>.delayed(widget.delay);
    }
    if (mounted && !_reduceMotion && widget.enabled) _controller.forward();
  }

  @override
  void didUpdateWidget(covariant LumaReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration ||
        oldWidget.offset != widget.offset ||
        oldWidget.scale != widget.scale) {
      _controller.duration = widget.duration;
      _configureAnimations();
    }
    if (widget.enabled && !oldWidget.enabled) {
      if (_reduceMotion) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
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
    if (!widget.enabled || _reduceMotion || MediaQuery.of(context).disableAnimations) {
      return widget.child;
    }
    return RepaintBoundary(
      child: FadeTransition(
        opacity: _opacity,
        child: SlideTransition(
          position: _position,
          child: ScaleTransition(
            scale: _scale,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Adds a restrained press response to cards and controls without changing
/// their hit-testing, InkWell, semantics, or navigation behavior.
class LumaPressMotion extends StatefulWidget {
  const LumaPressMotion({
    required this.child,
    this.pressedScale = .985,
    this.enabled = true,
    super.key,
  });

  final Widget child;
  final double pressedScale;
  final bool enabled;

  @override
  State<LumaPressMotion> createState() => _LumaPressMotionState();
}

class _LumaPressMotionState extends State<LumaPressMotion> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || MediaQuery.of(context).disableAnimations) {
      return widget.child;
    }
    return Listener(
      // A decorative child such as SizedBox has no hit-test entry of its own.
      // Opaque lets the wrapper receive pointer-down over the full child bounds
      // while still forwarding events through the normal gesture system.
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
