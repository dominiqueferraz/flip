import 'dart:ui';

import '../art.dart';
import '../rules.dart';
import '../sunday_ink_paint.dart';
import 'freight.dart';

void paintFreight(
  SundayInkPaint pieces,
  SceneArt art,
  Run run,
  double fraction,
) {
  final freight = run.mechanic as Freight;
  final canvas = pieces.canvas, center = pieces.view.center;
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = .045;
  final timber = const Color(0xffffc774);
  final ink = art.ink;
  for (final socket in freight.sockets) {
    final at = center(socket);
    // Four open corners read as a parking footprint even under a matching box.
    for (final sx in [-1.0, 1.0]) {
      for (final sy in [-1.0, 1.0]) {
        final corner = at + Offset(sx * .39, sy * .34);
        canvas.drawPath(
          Path()
            ..moveTo(corner.dx - sx * .16, corner.dy)
            ..lineTo(corner.dx, corner.dy)
            ..lineTo(corner.dx, corner.dy - sy * .13),
          stroke..color = art.goal,
        );
      }
    }
    canvas.drawCircle(at, .085, stroke..color = art.goal);
  }
  for (final crate in freight.crates) {
    var at = center(crate);
    if (pieces.motion &&
        crate == freight.pushedTo &&
        run.beat == freight.pushBeat) {
      at = Offset.lerp(
        center(freight.pushedFrom!),
        at,
        (fraction * 3).clamp(0.0, 1.0),
      )!;
    }
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: at, width: .60, height: .54),
      const Radius.circular(.044),
    );
    if (pieces.texture == null) {
      canvas.drawRRect(rect, Paint()..color = timber);
      canvas.drawRRect(rect, stroke..color = ink);
      canvas.drawLine(
        at + const Offset(-.21, -.18),
        at + const Offset(.21, .18),
        stroke,
      );
      canvas.drawLine(
        at + const Offset(.21, -.18),
        at + const Offset(-.21, .18),
        stroke,
      );
    } else {
      pieces.hardware(InkHardware.crate, rect.outerRect);
    }
    if (freight.sockets.contains(crate)) {
      canvas.drawCircle(at, .12, Paint()..color = art.goal);
      canvas.drawPath(
        Path()
          ..moveTo(at.dx - .065, at.dy)
          ..relativeLineTo(.045, .045)
          ..relativeLineTo(.085, -.10),
        stroke..color = const Color(0xfffff3dc),
      );
    }
  }
}
