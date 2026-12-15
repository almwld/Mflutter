import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudabbir_al_asrar/presentation/experience/luma_content_motion.dart';

void main() {
  Finder lumaTransition(Type type, Type owner) => find.descendant(
        of: find.byType(owner),
        matching: find.byType(type),
      );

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
    var fade = tester.widget<FadeTransition>(
      lumaTransition(FadeTransition, LumaReveal),
    );
    expect(fade.opacity.value, 0);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 500));

    fade = tester.widget<FadeTransition>(
      lumaTransition(FadeTransition, LumaReveal),
    );
    expect(fade.opacity.value, 1);
  });

  testWidgets('LumaPressMotion scales down while pressed and restores on release',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LumaPressMotion(
            child: SizedBox(
              key: ValueKey('press-target'),
              width: 120,
              height: 60,
            ),
          ),
        ),
      ),
    );

    final target = find.byKey(const ValueKey('press-target'));
    final gesture = await tester.startGesture(tester.getCenter(target));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    var scale = tester.widget<AnimatedScale>(
      lumaTransition(AnimatedScale, LumaPressMotion),
    );
    expect(scale.scale, lessThan(1));

    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    scale = tester.widget<AnimatedScale>(
      lumaTransition(AnimatedScale, LumaPressMotion),
    );
    expect(scale.scale, 1);
  });

  testWidgets('Luma motion respects the system reduced-motion setting',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: LumaReveal(child: Text('accessible content')),
          ),
        ),
      ),
    );

    expect(find.text('accessible content'), findsOneWidget);
    expect(
      lumaTransition(FadeTransition, LumaReveal),
      findsNothing,
    );
  });
}
