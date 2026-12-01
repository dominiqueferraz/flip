import 'dart:ui' as ui;

import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final level = Level({
    'id': 'ribbon',
    'title': 'Ribbon',
    'goal': 'Collect every bit.',
    'par': 1,
    'rows': ['.....', '.....', '>....', '.....', '....o'],
    'wrap': true,
    'need': 'bits',
    'tail': 2,
  });

  Future<int Function(double, double)> render(Run run) async {
    // At this size one cell occupies 100 pixels.
    final recorder = ui.PictureRecorder();
    BoardPainter(
      // Isolate ribbon pixels from the forecast several beats ahead.
      [run, run.advance()],
      .65,
      const SceneArt(PlayStyle.zen, 'trail'),
      double.infinity,
      const [],
    ).paint(ui.Canvas(recorder), const ui.Size(500, 500));
    final picture = recorder.endRecording();
    final image = await picture.toImage(500, 500);
    final pixels = (await image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    ))!;
    image.dispose();
    picture.dispose();
    return (x, y) =>
        pixels.getUint8(4 * ((100 * y).floor() * 500 + (100 * x).floor()) + 3);
  }

  test('moving bead draws its ribbon through the center of a turn', () async {
    final run = Run(level)
      ..position = const Cell(2, 2)
      ..body = [const Cell(2, 3), const Cell(1, 3)];
    final alpha = await render(run);
    expect(alpha(2.5, 2.75), greaterThan(200));
    expect(alpha(2.8, 2.5), greaterThan(200));
    expect(alpha(2.86, 2.94), 0);
  });

  test(
    'wrapped ribbon reaches both borders without crossing the board',
    () async {
      final run = Run(level)..body = [const Cell(4, 2), const Cell(4, 3)];
      final alpha = await render(run);
      expect(alpha(.22, 2.5), greaterThan(200));
      expect(alpha(4.78, 2.5), greaterThan(200));
      expect(alpha(2.27, 2.5), 0);
    },
  );
}
