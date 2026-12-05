import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/board_viewport.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/mechanics/furnace.dart';
import 'package:beam_blips/mechanics/studio_paint.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter_test/flutter_test.dart';

const _size = Size(300, 300);

Future<Image> _atlas(SceneArt art) async {
  final codec = await instantiateImageCodec(
    await File(art.pieceAtlas).readAsBytes(),
  );
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  return image;
}

Future<Uint8List> _pixels(void Function(Canvas) draw) async {
  final recorder = PictureRecorder();
  draw(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(300, 300);
  final bytes = await image.toByteData(format: ImageByteFormat.rawRgba);
  image.dispose();
  picture.dispose();
  return bytes!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the same mixed Zen board keeps its pigments on lacquer and washi',
    () async {
      final board = <String, dynamic>{
        'id': 'studio-paint',
        'title': 'Paint',
        'goal': 'Reach the exit.',
        'par': 1,
        'rows': ['>..o.', '.g..E', r'..\.b', '...#.', '.I...'],
        'paper': [
          [0, 2],
        ],
        'shields': [
          [1, 0],
        ],
        'needles': [
          [4, 3],
        ],
        'passages': [
          {
            'in': [0, 3],
            'out': [4, 4],
          },
        ],
        'rings': [
          [1, 3],
        ],
        'shafts': [
          [2, 3],
        ],
        'vents': [
          {'x': 3, 'y': 4, 'period': 4, 'hot': 1},
        ],
      };
      final level = Level(board, mechanic: Furnace(board));
      final start = Run(level), run = start.advance();
      expect(run.shielded, isTrue);
      const lacquer = SceneArt(PlayStyle.zen, 'shield'),
          washi = SceneArt(PlayStyle.zen, 'passage');
      expect(lacquer.backdrop, isNot(washi.backdrop));
      expect(lacquer.pieceAtlas, washi.pieceAtlas);
      final atlas = await _atlas(lacquer);
      addTearDown(atlas.dispose);
      Future<Uint8List> render(SceneArt art) => _pixels((c) {
        BoardPainter(preview(run), .4, art, 1, [
          start,
        ], texture: atlas).paint(c, _size);
      });
      final dark = await render(lacquer);
      expect(dark.any((v) => v != 0), isTrue);
      expect(await render(washi), orderedEquals(dark));
    },
  );

  test(
    'beam marks progress from dots to dashes to a solid occupied lane',
    () async {
      final level = Level({
        'id': 'beam-paint',
        'title': 'Pulse',
        'goal': 'Reach the exit.',
        'par': 1,
        'rows': ['>....', '.....', '.....', '.....', '....E'],
        'beams': [
          {
            'a': [0, 2],
            'b': [4, 2],
            'period': 4,
            'phase': 0,
          },
        ],
      });
      final run = Run(level), view = BoardViewport(_size, level, run.position);
      final y = (view.center(const Cell(2, 2)).dy * view.cell).floor();
      for (final style in PlayStyle.values) {
        final art = SceneArt(style, 'pulse'), atlas = await _atlas(art);
        addTearDown(atlas.dispose);
        Future<int> markedPixels(int beat) async {
          run.beat = beat;
          final pixels = await _pixels((c) {
            c.scale(view.cell);
            StudioPaint(c, art, atlas, view).beams(run);
          });
          return [
            for (int x = 45; x < 255; x++)
              if (pixels[(y * 300 + x) * 4 + 3] > 127) x,
          ].length;
        }

        final safe = await markedPixels(2),
            warning = await markedPixels(3),
            live = await markedPixels(4);
        expect(safe, greaterThan(0));
        expect(warning, greaterThan(safe));
        expect(live, 210);
        expect(warning, lessThan(live));
      }
    },
  );
}
