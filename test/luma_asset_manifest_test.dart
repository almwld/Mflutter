import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudabbir_al_asrar/presentation/experience/luma_template_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every imported Lottie asset is present and has provenance', () async {
    final manifest = jsonDecode(
      await rootBundle.loadString('assets/luma/asset_manifest.json'),
    ) as Map<String, dynamic>;
    final assets = manifest['assets'] as List<dynamic>;

    expect(assets, hasLength(3));
    for (final entry in assets.cast<Map<String, dynamic>>()) {
      final path = entry['path'] as String;
      final source = entry['source'] as String;
      expect(entry['renderer'], 'lottie');
      expect(entry['license'], 'MIT');
      expect(source, startsWith('https://github.com/'));
      final json = jsonDecode(await rootBundle.loadString(path));
      expect(json, isA<Map<String, dynamic>>());
    }
  });

  test('bundled Rive icon package is documented as a separate component library', () async {
    final manifest = jsonDecode(
      await rootBundle.loadString('assets/luma/asset_manifest.json'),
    ) as Map<String, dynamic>;
    final packages = manifest['packages'] as List<dynamic>;
    final rive = packages.cast<Map<String, dynamic>>().singleWhere(
          (entry) => entry['name'] == 'rive_animated_icon',
        );

    expect(rive['version'], '2.1.1');
    expect(rive['license'], 'MIT');
    expect(rive['status'], 'dependency_added');
  });

  test('all default screen bindings point to registered template ids', () {
    for (final templateId
        in LumaTemplateCatalog.defaultTemplateIdsByScreenId.values) {
      expect(LumaTemplateCatalog.byId.containsKey(templateId), isTrue);
    }
  });
}
