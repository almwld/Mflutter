import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mudabbir_al_asrar/services/islamic_companion_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('daily worship progress is persisted locally by date', () async {
    const service = IslamicCompanionService();
    final date = DateTime(2026, 12, 12);
    final initial = await service.loadToday(date: date);
    expect(initial.completedPrayers, 0);
    expect(initial.dhikrCount, 0);

    final updated = initial.copyWith(
      prayers: {...initial.prayers, 'الفجر': true, 'الظهر': true},
      dhikrCount: 12,
      quranPages: 3,
    );
    await service.saveToday(updated, date: date);

    final restored = await service.loadToday(date: date);
    expect(restored.completedPrayers, 2);
    expect(restored.dhikrCount, 12);
    expect(restored.quranPages, 3);
  });

  test('a new date starts with a clean daily state', () async {
    const service = IslamicCompanionService();
    await service.saveToday(
      IslamicCompanionState.empty().copyWith(dhikrCount: 50),
      date: DateTime(2026, 12, 12),
    );

    final nextDay = await service.loadToday(date: DateTime(2026, 12, 13));
    expect(nextDay.dhikrCount, 0);
  });
}
