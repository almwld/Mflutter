import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudabbir_al_asrar/presentation/experience/luma_screen_experience.dart';

void main() {
  Finder lumaTransition(Type type) => find.descendant(
        of: find.byType(LumaScreenExperience),
        matching: find.byType(type),
      );

  testWidgets('screen motion waits until its tab becomes active', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LumaScreenExperience(
          enabled: false,
          screenId: 'deferred-test',
          child: Text('screen content'),
        ),
      ),
    );

    expect(lumaTransition(SlideTransition), findsNothing);
    expect(lumaTransition(ScaleTransition), findsNothing);
    expect(find.text('screen content'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: LumaScreenExperience(
          enabled: true,
          screenId: 'deferred-test',
          child: Text('screen content'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    final slide = tester.widget<SlideTransition>(
      lumaTransition(SlideTransition),
    );
    final scale = tester.widget<ScaleTransition>(
      lumaTransition(ScaleTransition),
    );
    expect(slide.position.value, Offset.zero);
    expect(scale.scale.value, 1);
    expect(find.text('screen content'), findsOneWidget);
  });

  testWidgets('screen motion is omitted when reduced motion is requested',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: LumaScreenExperience(
            child: Text('accessible content'),
          ),
        ),
      ),
    );

    expect(lumaTransition(SlideTransition), findsNothing);
    expect(lumaTransition(ScaleTransition), findsNothing);
    expect(find.text('accessible content'), findsOneWidget);
  });

  testWidgets('changing a screen preset rebuilds its motion profile',
      (tester) async {
    Widget app(LumaMotionPreset preset) => MaterialApp(
          home: LumaScreenExperience(
            preset: preset,
            child: const Text('profile content'),
          ),
        );

    await tester.pumpWidget(app(LumaMotionPreset.knowledge));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(app(LumaMotionPreset.cosmos));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));

    final slide = tester.widget<SlideTransition>(
      lumaTransition(SlideTransition),
    );
    final scale = tester.widget<ScaleTransition>(
      lumaTransition(ScaleTransition),
    );
    expect(slide.position.value, Offset.zero);
    expect(scale.scale.value, 1);
    expect(find.text('profile content'), findsOneWidget);
  });
}
