import 'dart:math' show pi;
import 'dart:ui';

import '../art.dart';
import '../rules.dart';
import '../sunday_ink_paint.dart';
import 'masonry.dart';

void paintMasonry(
  SundayInkPaint pieces,
  SceneArt art,
  Run run,
  double fraction,
) {
  var state = run.mechanic as Masonry;
  final target = run.targetCell;
  // The light touches the face halfway through the rebound beat.
  if (fraction >= .5 && state.blocks(target, run.beat + 1)) {
    state = state.advance(
      run.position,
      target,
      run.direction,
      run.beat + 1,
      true,
    );
    if (!state.blocks(target, run.beat + 1)) {
      pieces.fracture(pieces.view.center(target), (fraction - .5) * 2);
    }
  }
  final canvas = pieces.canvas;
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = .045
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = art.ink;
  final clay = Paint()..color = const Color(0xffee9c66);
  final chalk = Paint()
    ..color = const Color(0xffffefd6)
    ..strokeWidth = .045
    ..strokeCap = StrokeCap.round;
  for (final entry in state.bricks.entries) {
    final center = pieces.view.center(entry.key);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    final brick = RRect.fromRectAndRadius(
      const Rect.fromLTRB(-.40, -.30, .40, .30),
      const Radius.circular(.04),
    );
    if (pieces.texture == null) {
      canvas.drawRRect(brick, clay);
      canvas.drawRRect(brick, outline);
      canvas.drawLine(
        const Offset(-.32, -.22),
        const Offset(-.12, -.22),
        chalk,
      );
    } else {
      pieces.hardware(InkHardware.brick, brick.outerRect);
    }
    if (entry.value != BrickFace.fresh) {
      // A vertical fissure leaves the side faces exposed, and vice versa.
      if (entry.value == BrickFace.needsVertical) canvas.rotate(pi / 2);
      final crack = Path()
        ..moveTo(.04, -.29)
        ..lineTo(-.07, -.08)
        ..lineTo(.04, .02)
        ..lineTo(-.05, .29);
      canvas.drawPath(crack, outline);
      for (final sign in [-1.0, 1.0]) {
        final arrow = Path()
          ..moveTo(sign * .29, -.07)
          ..lineTo(sign * .18, 0)
          ..lineTo(sign * .29, .07);
        canvas.drawPath(arrow, outline);
      }
    }
    canvas.restore();
  }
}
