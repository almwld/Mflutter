import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudabbir_al_asrar/presentation/experience/luma_screen_experience.dart';

void main() {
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

    var fade = tester.widget<FadeTransition>(find.byType(FadeTransition));
    expect(fade.opacity.value, 0);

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
    await tester.pump(const Duration(milliseconds: 600));

    fade = tester.widget<FadeTransition>(find.byType(FadeTransition));
    expect(fade.opacity.value, 1);
    expect(find.text('screen content'), findsOneWidget);
  });
}
