import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudabbir_al_asrar/presentation/experience/luma_content_motion.dart';

void main() {
  testWidgets('LumaReveal animates content after its stagger delay',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LumaReveal(
            delay: Duration(milliseconds: 180),
            child: Text('revealed content'),
          ),
        ),
      ),
    );

    expect(find.text('revealed content'), findsOneWidget);
    var fade = tester.widget<FadeTransition>(find.byType(FadeTransition));
    expect(fade.opacity.value, 0);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 500));

    fade = tester.widget<FadeTransition>(find.byType(FadeTransition));
    expect(fade.opacity.value, 1);
  });

  testWidgets('LumaPressMotion returns to its resting scale after release',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LumaPressMotion(
            child: SizedBox(key: const ValueKey('press-target'), width: 120, height: 60),
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('press-target'))));
    await tester.pump(const Duration(milliseconds: 180));
    var scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
    expect(scale.scale, lessThan(1));

    await gesture.up();
    await tester.pumpAndSettle();
    scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
    expect(scale.scale, 1);
  });

  testWidgets('Luma motion respects the system reduced-motion setting',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: const Scaffold(
            body: LumaReveal(child: Text('accessible content')),
          ),
        ),
      ),
    );

    expect(find.text('accessible content'), findsOneWidget);
    expect(find.byType(FadeTransition), findsNothing);
  });
}
