import 'dart:ui' as ui;

import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Compressed tablet rows put the two pivots at (150,114) and (150,190).
  // Their linking rod runs along x=150. The rest of the gap must be clear.
  Future<List<int>> gap(
    PlayStyle style,
    String first,
    String second,
    double age,
  ) async {
    final level = Level({
      'id': 'pair',
      'title': 'Pair',
      'goal': 'Reach the exit.',
      'par': 1,
      'rows': ['>....', '.$first...', '.$second...', '.....', '....E'],
    });
    final before = Run(level);
    final run = Run(level)..turnedAmber = {const Cell(1, 2)};
    final recorder = ui.PictureRecorder();
    BoardPainter(
      [run],
      age,
      SceneArt(style, 'swivel'),
      age,
      [before],
    ).paint(ui.Canvas(recorder), const ui.Size(500, 380));
    final picture = recorder.endRecording();
    final image = await picture.toImage(500, 380);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final result = <int>[
      for (var x = 90; x <= 210; x++)
        if ((x - 150).abs() > 6)
          for (var y = 150; y <= 153; y++) bytes.getUint32((y * 500 + x) * 4),
    ];
    image.dispose();
    picture.dispose();
    return result;
  }

  for (final style in PlayStyle.values) {
    test(
      '${style.label} leaves space between neighboring blades and their turn accents',
      () async {
        final clear = await gap(style, '.', '.', .25);
        for (final age in [0.0, .13, .27, .47, .9]) {
          for (final pair in [(r'\', '/'), ('/', r'\'), (r'\', 'q')]) {
            expect(
              await gap(style, pair.$1, pair.$2, age),
              clear,
              reason: '$pair at $age',
            );
          }
        }
      },
    );
  }
}
