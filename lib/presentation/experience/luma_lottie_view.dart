import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Flutter-native Lottie renderer for licensed local animation assets.
/// The widget does not fetch remote animations and can be paused off-screen.
class LumaLottieView extends StatelessWidget {
  const LumaLottieView({
    required this.assetPath,
    this.width,
    this.height,
    this.repeat = false,
    this.animate = true,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    super.key,
  });

  final String assetPath;
  final double? width;
  final double? height;
  final bool repeat;
  final bool animate;
  final BoxFit fit;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final shouldAnimate = animate && !MediaQuery.of(context).disableAnimations;
    return RepaintBoundary(
      child: Lottie.asset(
        assetPath,
        width: width,
        height: height,
        repeat: repeat,
        animate: shouldAnimate,
        fit: fit,
        alignment: alignment,
      ),
    );
  }
}
