import 'package:flutter_test/flutter_test.dart';
import 'package:mudabbir_al_asrar/presentation/experience/luma_template_catalog.dart';

void main() {
  group('LUMA 60-template catalog', () {
    test('contains exactly 60 unique template definitions', () {
      expect(LumaTemplateCatalog.all, hasLength(60));
      expect(LumaTemplateCatalog.hasUniqueIds, isTrue);
      expect(LumaTemplateCatalog.byId.keys, hasLength(60));
    });

    test('maps every template to an existing-screen path', () {
      for (final template in LumaTemplateCatalog.all) {
        expect(template.screenPath, startsWith('lib/presentation/screens/'));
        expect(template.screenPath, endsWith('.dart'));
        expect(template.id, isNotEmpty);
      }
    });

    test('keeps Mushaf and Quran reader routes outside LUMA motion', () {
      for (final template in LumaTemplateCatalog.all) {
        expect(template.screenPath, isNot(contains('/quran/')));
        expect(template.screenPath, isNot(contains('quran_page_screen.dart')));
        expect(template.screenPath, isNot(contains('quran_screen.dart')));
      }
    });

    test('marks displayed Quran source text as immutable', () {
      final sourceTextTemplates = LumaTemplateCatalog.all
          .where((template) => template.preserveSourceText)
          .toList(growable: false);
      expect(sourceTextTemplates, hasLength(2));
      expect(
        sourceTextTemplates.map((template) => template.id),
        containsAll(['daily_verse_card', 'great_verses_gallery']),
      );
    });

    test('does not claim animation assets are imported before verification', () {
      expect(LumaTemplateCatalog.all.every((template) => !template.assetImported), isTrue);
    });
  });

  group('LumaController', () {
    test('activates a known template and exposes its quality profile', () {
      final controller = LumaController();
      controller.activate('zodiac_wheel');

      expect(controller.sceneVisible, isTrue);
      expect(controller.activeTemplate?.screenPath, 'lib/presentation/screens/zodiac_screen.dart');
      expect(controller.activeTemplate?.renderer, LumaRenderer.rive);

      controller.setQuality(LumaQualityTier.low);
      expect(controller.quality, LumaQualityTier.low);
      controller.dispose();
    });

    test('rejects unknown template ids instead of silently reporting success', () {
      final controller = LumaController();
      expect(() => controller.activate('not-a-template'), throwsArgumentError);
      expect(controller.activeTemplateId, isNull);
      controller.dispose();
    });

    test('deactivates the scene when its screen is hidden', () {
      final controller = LumaController()..activate('cosmos_starfield');
      controller.setVisible(false);
      expect(controller.sceneVisible, isFalse);
      expect(controller.activeTemplateId, 'cosmos_starfield');
      controller.deactivate();
      expect(controller.activeTemplateId, isNull);
      controller.dispose();
    });
  });
}
