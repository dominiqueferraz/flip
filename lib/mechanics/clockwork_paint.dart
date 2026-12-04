import 'dart:math';

import 'package:flutter/widgets.dart';

import '../art.dart';
import '../rules.dart';
import '../sunday_ink_paint.dart';
import 'clockwork.dart';

void paintClockwork(
  SundayInkPaint pieces,
  SceneArt art,
  Run run,
  double fraction,
) {
  final clocks = (run.mechanic as Clockwork).clocks;
  final canvas = pieces.canvas;
  for (final entry in clocks.entries) {
    final p = pieces.view.center(entry.key);
    final clock = entry.value;
    final remaining = clock.remaining(run.beat);
    final radius = min(.42, pieces.view.mirrorClearance(run.level, entry.key));
    final rim = Rect.fromCircle(center: Offset.zero, radius: radius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.translate(p.dx, p.dy);
    pieces.hardware(InkHardware.gear, rim);
    final dial = pieces.texture == null ? rim : rim.deflate(radius * .19);
    canvas.drawOval(dial, Paint()..color = art.paper);
    // The dial loses a segment every beat and refills when the blade turns.
    final segment = 2 * pi / clock.every;
    for (var i = 0; i < clock.every; i++) {
      canvas.drawArc(
        dial.deflate(.023),
        -pi / 2 + i * segment + .10,
        segment - .20,
        false,
        stroke
          ..strokeWidth = .045
          ..color = i < remaining ? art.ink : art.ink.withValues(alpha: .22),
      );
    }
    canvas.rotate(clock.backslash(run.beat) ? pi / 4 : -pi / 4);
    final reach = radius * .81;
    final blade = RRect.fromRectAndRadius(
      Rect.fromLTRB(-reach, -.066, reach, .066),
      const Radius.circular(.05),
    );
    canvas.drawRRect(blade, Paint()..color = art.ink);
    for (final offset in [-.64, -.35, .35, .64]) {
      final x = offset * reach;
      canvas.drawLine(
        Offset(x - .015, -.035),
        Offset(x + .015, .035),
        stroke
          ..strokeWidth = .026
          ..color = art.paper,
      );
    }
    canvas.drawCircle(Offset.zero, .079, Paint()..color = art.ink);
    canvas.drawCircle(Offset.zero, .040, Paint()..color = art.paper);
    canvas.restore();
  }
}
