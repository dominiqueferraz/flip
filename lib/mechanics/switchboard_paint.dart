import 'dart:ui';

import '../art.dart';
import '../rules.dart';
import '../sunday_ink_paint.dart';
import 'switchboard.dart';

void paintSwitchboard(
  SundayInkPaint pieces,
  SceneArt art,
  Run run,
  double fraction,
) {
  final canvas = pieces.canvas;
  final state = run.mechanic as Switchboard;
  for (final entry in state.walls.entries) {
    final p = pieces.view.center(entry.key);
    final solid = state.switched == entry.value;
    final color = entry.value ? art.violet : art.goal;
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: p, width: .72, height: .60),
      const Radius.circular(.06),
    );
    if (solid) {
      pieces.hardware(InkHardware.relay, rect.outerRect);
      canvas.drawRRect(
        pieces.texture == null ? rect : rect.deflate(.095),
        Paint()..color = color,
      );
    }
    canvas.drawRRect(
      rect,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = solid && pieces.texture == null ? .06 : .025,
    );
    final stripes = Paint()
      ..color = solid ? art.paper : color
      ..strokeWidth = .04
      ..strokeCap = StrokeCap.round;
    for (final x in entry.value ? [-.085, .085] : [0.0]) {
      canvas.drawLine(
        p + Offset(x - .065, .12),
        p + Offset(x + .065, -.12),
        stripes,
      );
    }
  }
  for (final cell in state.switches) {
    final p = pieces.view.center(cell);
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: p, width: .65, height: .36),
      const Radius.circular(.18),
    );
    pieces.hardware(InkHardware.relay, rect.outerRect.inflate(.065));
    canvas.drawRRect(rect, Paint()..color = art.paper);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = art.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = .04,
    );
    canvas.drawCircle(
      p + Offset(state.switched ? .14 : -.14, 0),
      .127,
      Paint()..color = state.switched ? art.violet : art.goal,
    );
  }
}
