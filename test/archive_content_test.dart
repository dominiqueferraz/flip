import 'dart:io';

import 'package:beam_blips/art.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/game_audio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final readme = File('README.md').readAsStringSync();

  test('local README links resolve', () {
    for (final link in RegExp(r'\]\(([^)]+)\)').allMatches(readme)) {
      final uri = Uri.parse(link[1]!);
      if (uri.hasScheme || uri.path.isEmpty) continue;
      final path = Uri.decodeComponent(uri.path);
      expect(
        FileSystemEntity.typeSync(path),
        isNot(FileSystemEntityType.notFound),
        reason: path,
      );
    }
  });

  test('README reports the Classic board count', () async {
    final classic = await loadCatalog(rootBundle.loadString);
    final count = classic.expand((chapter) => chapter.levels).length;
    expect(readme, contains('all $count Classic levels'));
    expect(readme, contains('original $count boards'));
  });

  test('every chapter bundles its score and artwork in both editions', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets().toSet();
    final rows = <String>[];
    for (final chapter in [
      ...await loadCatalog(rootBundle.loadString),
      ...await loadTimedBook(rootBundle.loadString),
      ...await loadInsaneBook(rootBundle.loadString),
    ]) {
      final tracks = <String>[];
      for (final style in PlayStyle.values) {
        final track = MusicTrack.forBoard(chapter.id, style);
        expect(track, isNotNull, reason: '${chapter.id} ${style.name}');
        tracks.add(track!.file);
        final art = SceneArt(style, chapter.id);
        for (final path in [
          'assets/music/${track.file}.wav',
          art.backdrop,
          art.pieceAtlas,
        ]) {
          expect(assets.contains(path), isTrue, reason: path);
        }
      }
      rows.add(
        '| ${chapter.id} | ${tracks.join(' | ')} | ${chapter.levels.map((level) => level.id).join(', ')} |',
      );
    }
    final documented = File('soundtrack.md')
        .readAsLinesSync()
        .where((line) => line.startsWith('| '))
        .skip(2);
    expect(
      rows,
      orderedEquals(documented),
      reason: 'Check the music for each new or moved level and update soundtrack.md.',
    );
  });
}
