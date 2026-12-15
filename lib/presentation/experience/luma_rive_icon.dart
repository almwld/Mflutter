import 'package:flutter/material.dart';
import 'package:rive_animated_icon/rive_animated_icon.dart';

/// Small, accessible adapter for the ready-made MIT Rive icon collection.
/// It keeps the icon asset and state machine owned by the upstream package.
class LumaRiveIconButton extends StatelessWidget {
  const LumaRiveIconButton({
    required this.riveIcon,
    required this.tooltip,
    required this.onPressed,
    this.color = Colors.white,
    this.size = 28,
    this.strokeWidth = 2.5,
    super.key,
  });

  final RiveIcon riveIcon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color color;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: RiveAnimatedIcon(
        riveIcon: riveIcon,
        width: size,
        height: size,
        color: color,
        strokeWidth: strokeWidth,
        loopAnimation: false,
        semanticLabel: tooltip,
        onTap: onPressed,
      ),
    );
  }
}
