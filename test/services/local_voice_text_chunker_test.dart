import 'package:flutter_test/flutter_test.dart';
import 'package:mudabbir_al_asrar/services/local_voice_text_chunker.dart';

void main() {
  group('LocalVoiceTextChunker', () {
    test('splits Arabic text into bounded utterances without losing words', () {
      final input = List.filled(24, 'هذه').join(' ');
      final chunks = LocalVoiceTextChunker.split(input, maxCharacters: 20);
      expect(chunks, isNotEmpty);
      expect(chunks.every((chunk) => chunk.length <= 20), isTrue);
      expect(chunks.join(' '), input);
    });

    test('splits a single oversized token safely', () {
      final chunks = LocalVoiceTextChunker.split('أ' * 23, maxCharacters: 8);
      expect(chunks.map((chunk) => chunk.length), everyElement(lessThanOrEqualTo(8)));
      expect(chunks.join(), 'أ' * 23);
    });

    test('returns no utterances for whitespace-only input', () {
      expect(LocalVoiceTextChunker.split('   \n  '), isEmpty);
    });

    test('rejects a non-positive chunk limit', () {
      expect(() => LocalVoiceTextChunker.split('نص', maxCharacters: 0),
          throwsArgumentError);
    });
  });
}
