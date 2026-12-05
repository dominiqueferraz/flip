import 'dart:io';
import 'dart:ui';

import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'every Challenge chapter loads its reviewed portrait and eight-cell atlas',
    () async {
      final assets = <String>{};
      for (final style in PlayStyle.values) {
        for (var chapter = 1; chapter <= 6; chapter++) {
          final scene = SceneArt(style, 'insane-$chapter');
          expect(scene.setting, isNotNull);
          for (final path in [
            scene.pieceAtlas,
            scene.detailArt,
            scene.backdrop,
          ]) {
            expect(assets.add(path), isTrue);
            final buffer = await ImmutableBuffer.fromUint8List(
              await File(path).readAsBytes(),
            );
            final image = await ImageDescriptor.encoded(buffer);
            if (path == scene.pieceAtlas) {
              expect((image.width, image.height), (512, 256));
            } else if (path == scene.detailArt) {
              expect(image.width, image.height);
              if (style == PlayStyle.zen) {
                final codec = await image.instantiateCodec();
                final frame = await codec.getNextFrame();
                final pixels = await frame.image.toByteData();
                for (final y in [0, image.height - 1]) {
                  for (final x in [0, image.width - 1]) {
                    final alpha = pixels!.getUint8(
                      4 * (y * image.width + x) + 3,
                    );
                    expect(alpha, 0, reason: path);
                  }
                }
                frame.image.dispose();
                codec.dispose();
              }
            } else {
              expect(image.height, greaterThan(image.width));
            }
            image.dispose();
            buffer.dispose();
          }
        }
      }
    },
  );

  test(
    'all docks and balls stay accessible when the lead ball docks early',
    () {
      final level = Level({
        'id': 'insane-test',
        'title': 'Board',
        'goal': 'Dock all three.',
        'par': 0,
        'insane': true,
        'rows': ['>E....', ...List.filled(8, '......'), '>....E', '>....E'],
      });
      final launch = Run(level), later = launch.advance();
      for (final style in PlayStyle.values) {
        final scene = SceneArt(style, 'insane-4');
        for (final size in [const Size(360, 500), const Size(480, 790)]) {
          final startup = BoardPainter(
            preview(launch),
            0,
            scene,
            1,
            [],
            waitingToLaunch: true,
          );
          final labels = startup
              .semanticsBuilder(size)
              .map((n) => n.properties.label!)
              .toList();
          expect(
            labels.where((s) => s.contains('launch dock, points right')),
            hasLength(3),
          );
          expect(
            labels.where((s) => s.contains('Exit well, open')),
            hasLength(3),
          );
          for (final name in ['Dot', 'Stripe', 'Chevron']) {
            expect(labels.any((s) => s.contains('$name ball, ready')), isTrue);
          }
          final moving = BoardPainter(preview(later), .50, scene, 1, [launch]);
          final marks = moving.semanticsBuilder(size);
          expect(
            marks.any((m) => m.properties.label!.contains('Dot ball, docked')),
            isTrue,
          );
          for (final name in ['Stripe', 'Chevron']) {
            expect(
              marks.any(
                (m) => m.properties.label!.contains('$name ball, moving right'),
              ),
              isTrue,
            );
          }
          for (final mark in marks) {
            expect((Offset.zero & size).contains(mark.rect.center), isTrue);
          }
        }
      }
    },
  );
}
