import 'dart:ui';

import '../art.dart';
import '../rules.dart';
import '../sunday_ink_paint.dart';
import 'fault_lines.dart';

void paintFaultLines(
  SundayInkPaint pieces,
  SceneArt art,
  Run run,
  double fraction,
) {
  final state = run.mechanic as FaultLines;
  final canvas = pieces.canvas;
  final edge = Paint()
    ..color = art.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = .035;
  final seamInk = Paint()
    ..color = art.paper
    ..strokeWidth = .035
    ..style = PaintingStyle.stroke;
  for (final (s, seam) in state.seams.indexed) {
    for (var i = state.cleared[s]; i < seam.length; i++) {
      final p = pieces.view.center(seam[i]);
      final head = i == 0;
      final breaking = !head && i == state.cleared[s];
      final front = breaking && pieces.motion ? fraction : 0.0;
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: p,
          width: .71 - .10 * front,
          height: .59 - .08 * front,
        ),
        Radius.circular(head ? .14 : .04),
      );
      if (pieces.texture == null) {
        canvas.drawRRect(
          rect,
          Paint()..color = head || breaking ? art.amber : art.goal,
        );
        canvas.drawRRect(rect, edge);
      } else {
        pieces.hardware(InkHardware.foldedSheet, rect.outerRect);
        if (head) {
          canvas.drawCircle(p, .205, Paint()..color = art.amber);
        } else if (breaking) {
          canvas.drawRRect(rect.deflate(.075), edge..color = art.amber);
          edge.color = art.ink;
        }
      }
      if (head) {
        canvas.drawCircle(p, .15, seamInk..strokeWidth = .035);
        canvas.drawCircle(p, .06, Paint()..color = art.paper);
      } else {
        final crack = Path()
          ..moveTo(p.dx - .06, p.dy - .29)
          ..relativeLineTo(.12, .16)
          ..relativeLineTo(-.14, .17)
          ..lineTo(p.dx + .02, p.dy + .29);
        canvas.drawPath(
          crack,
          seamInk..strokeWidth = breaking ? .070 + .055 * front : .035,
        );
      }
      if (i + 1 < seam.length) {
        final q = pieces.view.center(seam[i + 1]);
        final delta = q - p;
        final unit = delta / delta.distance;
        final middle = Offset.lerp(p, q, .5)!;
        final side = Offset(-unit.dy, unit.dx);
        canvas.drawPath(
          Path()
            ..moveTo(
              middle.dx - unit.dx * .07 + side.dx * .055,
              middle.dy - unit.dy * .07 + side.dy * .055,
            )
            ..lineTo(middle.dx + unit.dx * .045, middle.dy + unit.dy * .045)
            ..lineTo(
              middle.dx - unit.dx * .07 - side.dx * .055,
              middle.dy - unit.dy * .07 - side.dy * .055,
            ),
          edge,
        );
      }
    }
  }
}
