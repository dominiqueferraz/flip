import 'dart:io';
import 'dart:ui';

import 'package:beam_blips/art.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/game_audio.dart';
import 'package:flutter_test/flutter_test.dart';

Future<(int, int)> imageSize(String asset) async {
  final buffer = await ImmutableBuffer.fromUint8List(
    await File(asset).readAsBytes(),
  );
  try {
    final image = await ImageDescriptor.encoded(buffer);
    try {
      return (image.width, image.height);
    } finally {
      image.dispose();
    }
  } finally {
    buffer.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'each timed and Challenge chapter has its own bundled score for each edition',
    () async {
      Future<String> load(String path) => File(path).readAsString();
      final classic = await loadCatalog(load);
      final timed = await loadTimedBook(load);
      final insane = await loadInsaneBook(load);
      final used = {
        for (final chapter in classic)
          for (final style in PlayStyle.values)
            MusicTrack.forBoard(chapter.id, style),
      };
      for (final chapter in [...timed, ...insane]) {
        for (final style in PlayStyle.values) {
          final track = MusicTrack.forBoard(chapter.id, style)!;
          expect(used.add(track), isTrue, reason: track.file);
          final edition = style == PlayStyle.zen ? 'zen-' : 'sunday-ink-';
          expect(track.file, startsWith(edition));
          expect(File('assets/music/${track.file}.wav').existsSync(), isTrue);
        }
      }
    },
  );
  test(
    'Classic expansions and timed groups have independent edition artwork',
    () async {
      Future<String> load(String path) => File(path).readAsString();
      final chapters = await loadCatalog(load);
      final timedGroups = await loadTimedBook(load);
      final settingNames = <String>{}, assetNames = <String>{};
      for (final chapter in [...chapters.skip(6), ...timedGroups]) {
        expect(chapter.zenGuide, isNot(chapter.guide));
        for (final level in chapter.levels) {
          expect(level.zenTitle, isNot(level.title), reason: level.id);
        }
        for (final style in PlayStyle.values) {
          final scene = SceneArt(style, chapter.id);
          expect(settingNames.add(scene.setting!.name), isTrue);
          if (scene.timed) {
            final (width, height) = await imageSize(scene.backdrop);
            expect(
              height,
              greaterThanOrEqualTo(width * 1.75),
              reason: scene.backdrop,
            );
            expect(await imageSize(scene.pieceAtlas), (
              1120,
              160,
            ), reason: scene.pieceAtlas);
          }
          for (final asset in [
            scene.backdrop,
            scene.detailArt,
            if (scene.timed) scene.pieceAtlas,
          ]) {
            expect(assetNames.add(asset), isTrue, reason: asset);
            expect(File(asset).lengthSync(), greaterThan(0));
          }
        }
      }
      expect(settingNames, hasLength(36));
    },
  );
}
