import 'package:flutter_test/flutter_test.dart';
import 'package:mudabbir_al_asrar/core/graphics/quran_dot_matrix_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('engine loads the canonical corpus and focuses real ayah references', () async {
    final engine = QuranDotMatrixEngine(columns: 79);
    addTearDown(engine.dispose);

    await engine.load();

    expect(engine.isReady, isTrue);
    expect(engine.totalAyahs, 6236);
    expect(engine.rowCount, greaterThan(0));
    expect(engine.focusVerse(1, 1), isTrue);
    expect(engine.activeCount, 1);
    expect(engine.dotAt(engine.focusedIndex!)?.reference, '1:1');
  });

  test('engine selects an entire surah from canonical ayah records', () async {
    final engine = QuranDotMatrixEngine();
    addTearDown(engine.dispose);

    await engine.load();

    expect(engine.selectSurah(1), 7);
    expect(engine.activeCount, 7);
    expect(engine.dots.where((dot) => engine.activeIndices.contains(dot.index))
        .every((dot) => dot.surahNumber == 1), isTrue);
  });

  test('engine rejects invalid column counts and invalid surah numbers', () async {
    expect(() => QuranDotMatrixEngine(columns: 0), throwsArgumentError);
    final engine = QuranDotMatrixEngine();
    addTearDown(engine.dispose);
    await engine.load();
    expect(() => engine.selectSurah(115), throwsRangeError);
  });
}
