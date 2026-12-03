import 'dart:ui';

import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/board_paint.dart';
import 'package:beam_blips/board_viewport.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/rules.dart';
import 'package:beam_blips/sunday_ink_paint.dart';
import 'package:beam_blips/zen_paint.dart';
import 'package:flutter_test/flutter_test.dart';

List<double> forecastXs(SceneArt art, Run run, double fraction) {
  final canvas = TestRecordingCanvas();
  final view = BoardViewport(const Size(700, 100), run.level, run.position);
  final route = preview(run);
  final BoardPaint pieces = art.parade
      ? SundayInkPaint(
          canvas,
          art,
          null,
          true,
          view,
          InkBlipPose.at(route, [], fraction, 1, motion: true),
        )
      : ZenPaint(canvas, art, null, true, view);
  pieces.forecast(route, fraction);
  // Circle centers and thread endpoints, in drawing order.
  return [
    for (final call in canvas.invocations)
      for (final point
          in call.invocation.positionalArguments.whereType<Offset>())
        point.dx,
  ];
}

void main() {
  final start = Run(
    Level({
      'id': 'wall',
      'title': 'Wall',
      'goal': 'Reach the exit.',
      'par': 0,
      'rows': ['E..>..#'],
    }),
  );
  final bounce = start.advance().advance();
  for (final art in [
    const SceneArt(PlayStyle.zen, 'flip'),
    const SceneArt(PlayStyle.zen, 'trail'),
    const SceneArt(PlayStyle.pocket, 'flip'),
  ]) {
    test('${art.style.label} ${art.chapter} forecast reverses at impact', () {
      final approach = forecastXs(art, start, .1);
      expect(approach, isNotEmpty);
      expect(approach, orderedEquals(approach.toList()..sort()));
      expect(approach, everyElement(inInclusiveRange(3.6, 6.0)));
      expect(forecastXs(art, bounce, .49), isEmpty);

      for (final fraction in [.5, .8]) {
        final outbound = forecastXs(art, bounce, fraction);
        expect(outbound, isNotEmpty);
        expect(
          outbound,
          orderedEquals(outbound.toList()..sort((a, b) => b.compareTo(a))),
        );
        expect(outbound, everyElement(lessThan(5.5 + 1 - fraction)));
      }
    });
  }
}
