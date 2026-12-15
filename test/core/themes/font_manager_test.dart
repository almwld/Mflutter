import 'package:flutter_test/flutter_test.dart';
import 'package:mudabbir_al_asrar/core/themes/font_manager.dart';

void main() {
  group('FontManager', () {
    test('maps Kufi to the bundled Raqq family', () {
      expect(FontManager.getFamily(MudabbirFont.kufi), 'Raqq');
    });

    test('maps hieroglyphic display to the bundled symbol family', () {
      expect(
        FontManager.getFamily(MudabbirFont.hieroglyphic),
        'NotoSansEgyptianHieroglyphs',
      );
    });

    test('builds a verse style using the selected family', () {
      final style = FontManager.verseStyle(font: MudabbirFont.kufi);
      expect(style.fontFamily, 'Raqq');
    });
  });
}
