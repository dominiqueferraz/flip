import 'dart:math';
import 'dart:ui';

import '../art.dart';
import '../rules.dart';
import '../sunday_ink_paint.dart';
import 'furnace.dart';

void paintFurnace(
  SundayInkPaint pieces,
  SceneArt art,
  Run run,
  double fraction,
) {
  final state = run.mechanic as Furnace;
  final canvas = pieces.canvas;
  for (final entry in state.vents.entries) {
    final vent = entry.value, p = pieces.view.center(entry.key);
    final firing = vent.fires(run.beat), warning = vent.warns(run.beat);
    final ring = Rect.fromCircle(center: p, radius: .315);
    final border = Paint()
      ..color = warning || firing ? art.danger : art.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = warning || firing ? .06 : .035;
    pieces.hardware(InkHardware.burner, ring);
    final opening = pieces.texture == null ? ring : ring.deflate(.085);
    canvas.drawOval(opening, Paint()..color = firing ? art.danger : art.paper);
    canvas.drawOval(ring, border);
    if (warning) canvas.drawCircle(p, .385, border..strokeWidth = .025);
    final slat = Paint()
      ..color = firing ? art.paper : art.ink
      ..strokeCap = StrokeCap.round
      ..strokeWidth = .040;
    for (final dx in [-.14, 0.0, .14]) {
      if (firing) {
        canvas.drawPath(
          Path()
            ..moveTo(p.dx + dx, p.dy + .15)
            ..relativeLineTo(-.045, -.12)
            ..relativeLineTo(.075, -.08)
            ..relativeLineTo(-.03, -.11),
          slat..style = PaintingStyle.stroke,
        );
      } else {
        canvas.drawLine(
          p + Offset(dx - .06, .12),
          p + Offset(dx + .06, -.12),
          slat,
        );
      }
    }
    // The dial advances only with game time, including during slow motion.
    final phase =
        (run.beat + fraction + vent.phase) % vent.period / vent.period;
    final marker = Offset.fromDirection(2 * pi * phase - pi / 2, .315);
    canvas.drawCircle(
      p + marker,
      .045,
      Paint()..color = firing ? art.paper : art.danger,
    );
  }
}
