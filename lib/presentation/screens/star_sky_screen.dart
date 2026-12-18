import '../experience/luma_screen_experience.dart';
import '../experience/luma_rive_icon.dart';
import '../experience/luma_gpu_scene_view.dart';
import '../experience/luma_template_catalog.dart';
import 'package:rive_animated_icon/rive_animated_icon.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// Immersive, full-screen star field for the Star Sky experience.
class StarSkyScreen extends StatefulWidget {
  const StarSkyScreen({super.key});

  @override
  State<StarSkyScreen> createState() => _StarSkyScreenState();
}

class _StarSkyScreenState extends State<StarSkyScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  bool _appResumed = true;
  bool _reduceMotion = false;
  bool _gpuMode = false;
  bool _gpuReady = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
    _syncAnimation();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (_reduceMotion != reduceMotion) _gpuReady = false;
    _reduceMotion = reduceMotion;
    _syncAnimation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_appResumed == resumed) return;
    if (mounted) {
      setState(() {
        _appResumed = resumed;
        if (!resumed) _gpuReady = false;
      });
    } else {
      _appResumed = resumed;
    }
    _syncAnimation();
  }

  void _syncAnimation() {
    final lumaEnabled = Provider.of<LumaController?>(context, listen: false)
            ?.isLumaEnabledForScreen('star_sky_screen') ??
        false;
    if (!_controller.isAnimating &&
        !lumaEnabled &&
        _appResumed &&
        !_reduceMotion &&
        (!_gpuMode || !_gpuReady)) {
      _controller.repeat();
    } else if ((lumaEnabled ||
            !_appResumed ||
            _reduceMotion ||
            (_gpuMode && _gpuReady)) &&
        _controller.isAnimating) {
      _controller.stop();
      if (_reduceMotion) _controller.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lumaController = Provider.of<LumaController?>(context);
    final quality = lumaController?.quality ?? LumaQualityTier.low;
    final lumaEnabled =
        lumaController?.isLumaEnabledForScreen('star_sky_screen') ?? false;
    return LumaScreenExperience(
      screenId: 'star_sky_screen',
      preset: LumaMotionPreset.cosmos,
      lumaContentBuilder: (context) => Align(
        alignment: Alignment.topRight,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: 4, right: 4),
            child: IconButton.filledTonal(
              tooltip: 'إغلاق مشهد السماء',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        ),
      ),
      child: Scaffold(
      backgroundColor: const Color(0xFF030712),
      body: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            LumaGpuSceneView(
              sceneId: 'particle-space',
              quality: quality,
              enabled: _gpuMode && _appResumed && !_reduceMotion && !lumaEnabled,
              onEvent: (event) {
                if (event['type'] == 'gpu_ready' && mounted) {
                  setState(() => _gpuReady = true);
                  _syncAnimation();
                } else if ((event['type'] == 'gpu_error' ||
                        event['type'] == 'webview_error') &&
                    mounted) {
                  setState(() {
                    _gpuMode = false;
                    _gpuReady = false;
                  });
                  _syncAnimation();
                }
              },
              fallback: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => CustomPaint(
                  painter: _StarFieldPainter(_controller.value),
                ),
              ),
            ),
            Positioned(
              top: 18,
              left: 18,
              child: SafeArea(
                child: Material(
                  color: Colors.white.withOpacity(.08),
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: _gpuMode ? 'العودة إلى عرض Flutter' : 'تفعيل مشهد GPU',
                    onPressed: () {
                      setState(() {
                        _gpuMode = !_gpuMode;
                        _gpuReady = false;
                      });
                      _syncAnimation();
                    },
                    icon: Icon(
                      _gpuMode ? Icons.memory_rounded : Icons.auto_awesome_motion_rounded,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 18,
              right: 18,
              child: SafeArea(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.08),
                    shape: BoxShape.circle,
                  ),
                  child: LumaRiveIconButton(
                    riveIcon: RiveIcon.cross,
                    tooltip: 'إغلاق',
                    color: Colors.white70,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
              ),
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 34,
              child: SafeArea(
                child: IgnorePointer(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'STAR SKY',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          letterSpacing: 5,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                      SizedBox(height: 7),
                      Text(
                        'سماء النجوم',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ));
  }
}

class _StarFieldPainter extends CustomPainter {
  _StarFieldPainter(this.progress);

  final double progress;

  static final List<_Star> _stars = List.generate(230, (index) {
    final random = math.Random(index * 7919 + 17);
    return _Star(
      random.nextDouble(),
      random.nextDouble(),
      .35 + random.nextDouble() * 1.45,
      random.nextDouble() * math.pi * 2,
      .35 + random.nextDouble() * .65,
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final background = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-.25, -.35),
        radius: 1.2,
        colors: [Color(0xFF172554), Color(0xFF080F25), Color(0xFF02040C)],
        stops: [0, .48, 1],
      ).createShader(bounds);
    canvas.drawRect(bounds, background);

    final nebula = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF4F46E5).withOpacity(.13),
          const Color(0xFF0EA5E9).withOpacity(.035),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * .72, size.height * .36),
        radius: size.shortestSide * .62,
      ));
    canvas.drawRect(bounds, nebula);

    for (final star in _stars) {
      final twinkle = .55 +
          .45 * math.sin(progress * math.pi * 2 + star.phase);
      final drift = math.sin(progress * math.pi * 2 + star.phase) * .0018;
      final center = Offset(
        (star.x + drift) * size.width,
        star.y * size.height,
      );
      final paint = Paint()
        ..color = Colors.white.withOpacity(star.opacity * twinkle);
      canvas.drawCircle(center, star.radius, paint);

      if (star.radius > 1.45) {
        final glow = Paint()
          ..color = const Color(0xFFBFDBFE).withOpacity(.12 * twinkle)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
        canvas.drawCircle(center, star.radius * 2.8, glow);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StarFieldPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _Star {
  const _Star(this.x, this.y, this.radius, this.phase, this.opacity);

  final double x;
  final double y;
  final double radius;
  final double phase;
  final double opacity;
}
