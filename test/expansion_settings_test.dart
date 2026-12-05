import 'dart:io';

import 'package:beam_blips/art.dart';
import 'package:beam_blips/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'every expansion has two independent settings on the same boards',
    () async {
      final chapters = await loadCatalog((path) => File(path).readAsString());
      final settingNames = <String>{}, assetNames = <String>{};
      for (final chapter in chapters.skip(6)) {
        expect(chapter.zenGuide, isNot(chapter.guide));
        for (final level in chapter.levels) {
          expect(level.zenTitle, isNot(level.title), reason: level.id);
        }
        for (final style in PlayStyle.values) {
          final scene = SceneArt(style, chapter.id);
          expect(settingNames.add(scene.setting!.name), isTrue);
          for (final asset in [scene.backdrop, scene.detailArt]) {
            expect(assetNames.add(asset), isTrue, reason: asset);
            expect(File(asset).lengthSync(), greaterThan(0));
          }
        }
      }
      expect(settingNames, hasLength(24));
    },
  );
}
