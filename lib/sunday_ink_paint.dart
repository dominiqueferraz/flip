import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'art.dart';
import 'board_paint.dart';
import 'board_viewport.dart';
import 'rules.dart';

// Column order of the second row of the Sunday Ink atlas.
enum InkHardware { brick, foldedSheet, relay, crate, burner, gear }

enum InkBlipMoment { rolling, eject, hit, pickup, tunnel, sink, stunned }

/// Sample the same beat as the ball. Holding to slow down also slows its acting.
class InkBlipPose {
  const InkBlipPose(this.moment, this.amount, this.direction);
  final InkBlipMoment moment;
  final double amount;
  final Point<int> direction;

  static InkBlipPose at(
    List<Run> route,
    List<Run> history,
    double fraction,
    double drop, {
    required bool motion,
  }) {
    final run = route.first;
    final previous = history.lastOrNull;
    final next = route.length > 1 ? route[1] : null;
    final heading = run.direction;
    if (run.collision != null) {
      return InkBlipPose(
        InkBlipMoment.stunned,
        1,
        previous?.direction ?? heading,
      );
    }
    if (next?.hasHitAt(fraction) == true) {
      return InkBlipPose(InkBlipMoment.stunned, 1, heading);
    }
    final resting = InkBlipPose(InkBlipMoment.rolling, 0, heading);
    if (!motion) return resting;
    if (run.won && run.level.exit != null) {
      return InkBlipPose(InkBlipMoment.sink, .6 + .4 * drop, heading);
    }
    if (next?.bounced == true && fraction >= .32 && fraction < .85) {
      // Maximum compression at the reversal, halfway through the beat.
      final strength = fraction < .5
          ? (fraction - .32) / .18
          : (.85 - fraction) / .35;
      return InkBlipPose(InkBlipMoment.hit, strength, heading);
    }
    if (next != null &&
        !next.bounced &&
        run.transfersTo(next) &&
        fraction > .60) {
      // lightAt crosses between mouths at .85. Pinch at the discontinuity.
      final strength = fraction <= .85
          ? (fraction - .60) / .25
          : 1 - (fraction - .85) / .35;
      return InkBlipPose(InkBlipMoment.tunnel, strength, heading);
    }
    final launchDuration = next?.bounced == true ? .32 : .52;
    if (run.beat == 0 && fraction < launchDuration) {
      return InkBlipPose(
        InkBlipMoment.eject,
        sin(pi * fraction / launchDuration),
        heading,
      );
    }
    if (previous != null && !run.bounced) {
      if (previous.transfersTo(run) && fraction < .20) {
        return InkBlipPose(
          InkBlipMoment.tunnel,
          (.20 - fraction) / .35,
          heading,
        );
      }
      if (fraction < .72 &&
          (run.pickupCount > previous.pickupCount ||
              run.violet != previous.violet ||
              (!previous.shielded && run.shielded))) {
        return InkBlipPose(InkBlipMoment.pickup, 1 - fraction / .72, heading);
      }
      if (heading != previous.direction && fraction < .44) {
        return InkBlipPose(
          InkBlipMoment.hit,
          1 - fraction / .44,
          previous.direction,
        );
      }
    }
    return resting;
  }
}

/// Printed stock, cut-paper hardware and screen inks from the comic study.
class SundayInkPaint extends BoardPaint {
  SundayInkPaint(
    this.canvas,
    this.art,
    this.texture,
    this.motion,
    this.view,
    this.pose,
  );
  @override
  final Canvas canvas;
  final SceneArt art;
  final ui.Image? texture;
  @override
  final bool motion;
  final InkBlipPose pose;
  @override
  final BoardViewport view;
  static const ink = Color(0xff461331),
      cream = Color(0xfffff5cc),
      mint = Color(0xff69e4ba),
      coral = Color(0xfffa443e),
      violet = Color(0xff9944df),
      honey = Color(0xffffbe48);

  void line(Offset a, Offset b, Color color, double width) => canvas.drawLine(
    a,
    b,
    Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width,
  );
  void disc(Offset p, double radius, Color color) =>
      canvas.drawCircle(p, radius, Paint()..color = color);
  void ring(Offset p, double radius, Color color, double weight) =>
      canvas.drawCircle(
        p,
        radius,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = weight,
      );
  void polygon(List<Offset> vertices, Color color) => canvas.drawPath(
    Path()..addPolygon(vertices, true),
    Paint()..color = color,
  );
  void hardware(InkHardware part, Rect rect) => stamp(part.index, rect, row: 1);

  void stamp(int column, Rect rect, {int row = 0}) {
    final image = texture;
    if (image != null) {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(128.0 * column + 2, 128.0 * row + 2, 124, 124),
        rect,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
  }

  @override
  void edge(Rect bounds, bool wraps) {
    // A translucent paper wash and fine rules keep the printed corners visible.
    canvas.drawRect(
      bounds.inflate(.075),
      Paint()..color = art.paper.withValues(alpha: .30),
    );
    final grid = ink.withValues(alpha: .11);
    for (var x = 1.0; x < bounds.right; x++) {
      line(Offset(x, bounds.top), Offset(x, bounds.bottom), grid, .012);
    }
    for (var y = view.rowPitch; y < bounds.bottom; y += view.rowPitch) {
      line(Offset(bounds.left, y), Offset(bounds.right, y), grid, .012);
    }
    if (wraps) {
      canvas.drawRect(
        bounds,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .034
          ..color = art.goal,
      );
    }
  }

  @override
  void mirror(
    Offset p,
    bool backslash,
    bool spring,
    double flipAge,
    double? hitAge,
    double reach,
    double clearance,
  ) {
    final age = spring ? hitAge : flipAge;
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: clearance)),
    );
    final angle = backslash ? pi / 4 : -pi / 4;
    final turning = motion && age != null && age >= 0 && age < .5;
    canvas.rotate(turning ? angle * (1 - 2 * pow(1 - 2 * age, 2)) : angle);
    final half = min(.65, reach * sqrt2) - .075;
    final a = Offset(-half, 0), b = Offset(half, 0);
    if (motion && age != null && age >= 0 && age < .72) {
      final accent = (spring ? honey : ink).withValues(
        alpha: (1 - age / .72) * .84,
      );
      for (final sign in [-1.0, 1.0]) {
        for (final dy in [.14, .22]) {
          line(
            Offset(sign * half * .53, sign * dy),
            Offset(sign * half * .82, sign * (dy + .055)),
            accent,
            .029,
          );
        }
      }
    }
    line(a, b, ink, .22);
    line(a, b, spring ? honey : mint, .15);
    if (spring) {
      for (final sign in [-1.0, 1.0]) {
        line(
          Offset(sign * half * .43, -.047),
          Offset(sign * half * .81, -.047),
          cream,
          .034,
        );
      }
    } else {
      stamp(4, Rect.fromLTRB(-half, -.076, half, .07));
    }
    disc(Offset.zero, .118, ink);
    disc(Offset.zero, .080, spring ? honey : cream);
    if (!spring) stamp(5, Rect.fromCircle(center: Offset.zero, radius: .108));
    if (spring) {
      line(const Offset(-.03, .03), const Offset(.03, -.03), ink, .026);
    }
    canvas.restore();
  }

  @override
  void glass(Offset p, double impact) {
    final r = RRect.fromRectAndRadius(
      Rect.fromCircle(center: p, radius: .375),
      const Radius.circular(.035),
    );
    canvas.drawRRect(r, Paint()..color = const Color(0xc8b6f7df));
    canvas.drawRRect(
      r,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = .041,
    );
    polygon([
      p + const Offset(-.34, .34),
      p + const Offset(.34, .34),
      p + const Offset(.34, -.34),
      p + const Offset(.25, -.23),
      p + const Offset(.25, .25),
    ], const Color(0xff63bfae));
    line(
      p + const Offset(-.28, -.07),
      p + const Offset(-.09, -.27),
      cream,
      .047,
    );
    line(p + const Offset(-.28, .08), p + const Offset(.04, -.24), cream, .027);
    if (impact > 0) {
      for (final (elbow, tip) in [
        (const Offset(.07, -.13), const Offset(.28, -.35)),
        (const Offset(-.15, .02), const Offset(-.34, -.08)),
        (const Offset(.07, .16), const Offset(-.02, .34)),
      ]) {
        line(p, p + elbow, ink, .026);
        line(p + elbow, p + Offset.lerp(elbow, tip, impact)!, ink, .018);
      }
    }
  }

  @override
  void fracture(Offset p, double age) {
    if (!motion || age >= 1) return;
    for (var i = 0; i < 5; i++) {
      final axis = Offset.fromDirection(i * 2 * pi / 5 + .3);
      final pos = p + axis * (.17 + .32 * age);
      final side = Offset(-axis.dy, axis.dx);
      polygon([
        pos + axis * .094,
        pos + side * .055,
        pos - side * .047,
      ], ink.withValues(alpha: 1 - age));
      polygon([
        pos + axis * .065,
        pos + side * .03,
        pos - side * .027,
      ], mint.withValues(alpha: 1 - age));
    }
  }

  void _colorPrint(int group, bool violetPrint, bool active) {
    final paper = violetPrint ? const Color(0xff8538d3) : cream;
    // Keep waiting discs slightly smaller than the active bursts.
    if (!active) canvas.scale(.92);
    canvas.save();
    if (active) canvas.scale(.68);
    // The offset second impression stays visible below the cut edge.
    final shape = active
        ? (Path()..addPolygon([
            for (var i = 0; i < 18; i++)
              Offset.fromDirection(
                i * pi / 9,
                i.isOdd
                    ? .29
                    : i % 4 == 0
                    ? .402
                    : .365,
              ),
          ], true))
        : (Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: .256)));
    final outline = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = active ? .032 : .023;
    final shadow = shape.shift(
      active ? const Offset(.026, .039) : const Offset(.016, .025),
    );
    canvas.drawPath(shadow, Paint()..color = active ? coral : ink);
    canvas.drawPath(shadow, outline);
    canvas.drawPath(shape, Paint()..color = paper);
    canvas.save();
    canvas.clipPath(shape);
    final dots = Paint()
      ..color = violetPrint ? const Color(0xff59209a) : const Color(0xffffb34d);
    for (var y = -4; y <= 5; y++) {
      for (var x = -5; x <= 5; x++) {
        final point = Offset((x + (y.isOdd ? .5 : 0)) * .072, y * .067);
        if (point.dx + point.dy > .13) canvas.drawCircle(point, .017, dots);
      }
    }
    canvas.restore();
    canvas.drawPath(shape, outline);
    if (active) {
      for (final angle in [-2.68, -2.26, -.32]) {
        line(
          Offset.fromDirection(angle, .412),
          Offset.fromDirection(angle, .46),
          ink,
          .024,
        );
      }
    }
    canvas.restore();
    canvas.scale(.81);
    canvas.skew(-.16, 0);
    if (violetPrint) {
      pickupDigit(group, ink, .119);
      pickupDigit(group, const Color(0xfffffcf2), .084);
    } else {
      pickupDigit(group, ink, .085);
    }
  }

  @override
  void numberedPickup(
    Offset p,
    int group, {
    required bool active,
    bool? violet,
  }) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(-.10);
    if (violet != null) {
      _colorPrint(group, violet, active);
    } else if (active) {
      final burst = Path()
        ..addPolygon([
          for (var i = 0; i < 20; i++)
            Offset.fromDirection(i * pi / 10, i.isEven ? .384 : .286),
        ], true);
      final outline = Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = .038;
      canvas.drawPath(burst.shift(const Offset(.016, .034)), outline);
      canvas.drawPath(burst, Paint()..color = honey);
      canvas.drawPath(burst, outline);
      disc(Offset.zero, .242, const Color(0xffffe367));
      line(const Offset(-.175, -.128), const Offset(-.13, -.176), cream, .034);
    } else {
      canvas.scale(.84);
      disc(const Offset(.013, .028), .306, ink);
      disc(Offset.zero, .29, cream);
      ring(Offset.zero, .29, ink, .032);
      ring(Offset.zero, .237, coral, .017);
    }
    if (violet == null) pickupDigit(group, ink, active ? .083 : .067);
    canvas.restore();
  }

  @override
  void bit(Offset p, {bool? violet}) {
    if (violet != null) {
      if (violet) {
        final rect = Rect.fromCircle(center: p, radius: .21);
        polygon([
          rect.topCenter,
          rect.centerRight,
          rect.bottomCenter,
          rect.centerLeft,
        ], ink);
        final fill = rect.deflate(.045);
        polygon([
          fill.topCenter,
          fill.centerRight,
          fill.bottomCenter,
          fill.centerLeft,
        ], SundayInkPaint.violet);
      } else {
        disc(p, .17, ink);
        disc(p, .12, cream);
      }
      return;
    }
    final rect = Rect.fromCircle(center: p, radius: .20);
    if (texture == null) {
      polygon([
        rect.topCenter,
        rect.centerRight,
        rect.bottomCenter,
        rect.centerLeft,
      ], art.goal);
    } else {
      stamp(2, rect);
    }
    for (final d in [const Offset(.22, -.17), const Offset(-.19, .08)]) {
      line(
        p + d - const Offset(.035, 0),
        p + d + const Offset(.035, 0),
        ink,
        .018,
      );
      line(
        p + d - const Offset(0, .051),
        p + d + const Offset(0, .051),
        ink,
        .018,
      );
    }
  }

  @override
  void sourceSurface(Path hood, Rect mouth) {
    canvas.drawPath(hood, Paint()..color = mint);
    canvas.drawPath(
      hood,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .040
        ..color = ink,
    );
    line(const Offset(-.225, -.22), const Offset(-.11, -.25), cream, .031);
    final rim = mouth.inflate(.057);
    canvas.drawOval(rim, Paint()..color = ink);
    stamp(3, rim);
    canvas.drawOval(mouth.inflate(.024), Paint()..color = cream);
    canvas.save();
    canvas.clipPath(Path()..addOval(mouth));
    canvas.drawOval(mouth, Paint()..color = coral);
    canvas.drawOval(mouth.shift(const Offset(-.055, 0)), Paint()..color = ink);
    canvas.restore();
    for (final dy in [-.067, .067]) {
      line(Offset(-.285, dy), const Offset(-.217, 0), ink, .039);
    }
  }

  @override
  void exit(Offset p, bool open) {
    final mouth = wellMouth(p);
    final outer = mouth.inflate(.072);
    canvas.drawOval(outer, Paint()..color = ink);
    stamp(3, outer);
    canvas.drawOval(
      mouth.inflate(.035),
      Paint()..color = open ? mint : const Color(0xffad8994),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(mouth));
    canvas.drawRect(
      mouth,
      Paint()..color = open ? const Color(0xff9b526a) : const Color(0xffd9b398),
    );
    if (open) {
      for (final dx in [-.21, -.06, .09, .24]) {
        line(p + Offset(dx, -.16), p + Offset(dx - .035, -.052), ink, .017);
      }
      canvas.drawOval(mouth.shift(const Offset(0, .105)), Paint()..color = ink);
    } else {
      for (final dx in [-.26, -.08, .10, .28]) {
        line(p + Offset(dx - .08, .18), p + Offset(dx + .08, -.18), ink, .032);
      }
    }
    canvas.restore();
    canvas.drawArc(
      mouth.inflate(.033),
      .30,
      pi * .64,
      false,
      Paint()
        ..color = cream
        ..style = PaintingStyle.stroke
        ..strokeWidth = .025,
    );
  }

  @override
  void tintRing(Offset p, bool tinted) {
    final fill = tinted ? violet : cream;
    ring(p, .285, ink, .125);
    ring(p, .285, fill, .068);
    if (tinted) {
      polygon([
        p - const Offset(0, .10),
        p + const Offset(.083, 0),
        p + const Offset(0, .10),
        p - const Offset(.083, 0),
      ], ink);
    } else {
      disc(p, .077, ink);
      disc(p, .047, cream);
    }
  }

  @override
  void bar(Offset p, bool tinted, bool passes) {
    final fill = tinted ? violet : cream;
    for (final dx in [-.20, 0.0, .20]) {
      final a = p + Offset(dx, passes ? .12 : -.28), b = p + Offset(dx, .28);
      line(a, b, ink, .12);
      line(a, b, fill, .067);
      line(a, a + const Offset(0, .055), cream, .023);
    }
  }

  @override
  void wall(Offset p) {
    final face = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: p,
        width: .91,
        height: min(.91, view.rowPitch - .07),
      ),
      const Radius.circular(.075),
    );
    canvas.drawRRect(face, Paint()..color = ink);
    line(
      face.outerRect.topLeft + const Offset(.09, .07),
      face.outerRect.topRight + const Offset(-.10, .07),
      const Color(0xff93516b),
      .032,
    );
  }

  @override
  void gate(Offset p, bool open) {
    for (final dx in [-.21, 0.0, .21]) {
      final a = p + Offset(dx, open ? .23 : -.27), b = p + Offset(dx, .31);
      line(a, b, ink, .14);
      line(a, b, open ? mint : coral, .085);
      if (!open) {
        for (final dy in [-.16, .045, .24]) {
          line(
            p + Offset(dx - .028, dy + .02),
            p + Offset(dx + .028, dy - .02),
            cream,
            .033,
          );
        }
      }
    }
  }

  @override
  void sweeper(Offset start, Offset end, Offset p) {
    line(start, end, ink.withValues(alpha: .64), .033);
    for (final stop in [start, end]) {
      disc(stop, .07, ink);
      disc(stop, .031, cream);
    }
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(pi / 4);
    final shape = RRect.fromRectAndRadius(
      Rect.fromCircle(center: Offset.zero, radius: .215),
      const Radius.circular(.045),
    );
    canvas.drawRRect(shape, Paint()..color = coral);
    canvas.save();
    canvas.clipRRect(shape);
    for (final x in [-.15, .09]) {
      line(Offset(x - .14, .23), Offset(x + .14, -.23), cream, .059);
    }
    canvas.restore();
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .04
        ..color = ink,
    );
    canvas.restore();
  }

  @override
  void tunnel(Offset p) {
    disc(p, .33, ink);
    ring(p, .255, violet, .065);
    ring(p, .148, cream, .028);
  }

  @override
  void latch(Offset p, int count, int charges) {
    for (var i = 0; i < count; i++) {
      final a = p + Offset((i - (count - 1) / 2) * .20, -.17),
          b = a + const Offset(0, .34);
      line(a, b, ink, .16);
      line(a, b, i < charges ? honey : const Color(0xff8d6475), .096);
      disc(a, .027, cream);
    }
  }

  @override
  void ribbonSegment(Offset a, Offset b) {
    line(a, b, ink, .19);
    line(a, b, mint, .125);
    line(a, b, cream, .031);
  }

  @override
  void forecastBeat(Run from, Run to, int index, double fraction, double end) {
    for (var j = 0; j < 4; j++) {
      final f = j / 4;
      if (f >= end || (index == 0 && f <= fraction + .12)) continue;
      disc(
        view.center(from.lightAt(to, f)),
        .033,
        ink.withValues(alpha: .80 - .071 * index),
      );
    }
  }

  @override
  void wake(List<Run> history, List<Run> route, double fraction) {
    if (!motion || art.chapter == 'trail') return;
    final beats = [...history, ...route.take(2)];
    final end = history.length + (route.length > 1 ? fraction : 0.0);
    final start = end - 1.16;
    for (var i = max(0, start.floor()); i < end.ceil(); i++) {
      final from = beats[i], to = beats[i + 1];
      final color = from.violet ? violet : coral;
      for (final (a, b, t0, t1) in spans(
        from,
        to,
        max(0, start - i),
        min(1, end - i),
      )) {
        final n = Offset.fromDirection((b - a).direction + pi / 2);
        final w0 = .085 * (i + t0 - start) / 1.16,
            w1 = .085 * (i + t1 - start) / 1.16;
        for (final (scale, fill) in [
          (1.4, color.withValues(alpha: .33)),
          (1.0, color),
          (.51, cream),
        ]) {
          polygon([
            a + n * (scale * w0),
            b + n * (scale * w1),
            b - n * (scale * w1),
            a - n * (scale * w0),
          ], fill);
        }
        if ((b - a).distance > .36) {
          final d = b - a;
          line(
            a + d * .18 + n * .12,
            a + d * .53 + n * .12,
            ink.withValues(alpha: .76),
            .018,
          );
          line(
            a + d * .32 - n * .14,
            a + d * .50 - n * .14,
            ink.withValues(alpha: .72),
            .014,
          );
        }
      }
    }
  }

  @override
  void bead(Offset p, bool tinted) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    final t = pose.amount;
    final vertical = pose.direction.y != 0;
    final (along, across) = switch (pose.moment) {
      InkBlipMoment.eject => (1 + .40 * t, 1 - .24 * t),
      InkBlipMoment.hit => (1 - .36 * t, 1 + .24 * t),
      InkBlipMoment.tunnel => (1 - .48 * t, 1 - .72 * t),
      _ => (1.0, 1.0),
    };
    canvas.scale(vertical ? across : along, vertical ? along : across);
    if (pose.direction.x < 0) canvas.scale(-1, 1);
    switch (pose.moment) {
      case InkBlipMoment.sink:
        canvas.rotate(.30 * t);
        canvas.scale(1 - .28 * t, 1 + .20 * t);
      case InkBlipMoment.pickup:
        canvas.rotate(-.20 * t);
        canvas.scale(1 + .12 * t);
      case InkBlipMoment.stunned:
        canvas.rotate(-.26);
      default:
        break;
    }
    final rect = Rect.fromCircle(center: Offset.zero, radius: .313);
    drawBlip(rect, tinted);
    canvas.restore();
  }

  void drawBlip(Rect rect, bool tinted) {
    if (texture == null) {
      disc(Offset.zero, .293, ink);
      disc(Offset.zero, .254, tinted ? violet : coral);
      for (final x in [0.0, .14]) {
        final eye = Offset(x, -.11);
        disc(eye, .075, ink);
        disc(eye, .061, cream);
        disc(eye + const Offset(.028, -.012), .030, ink);
      }
    }
    stamp(tinted ? 1 : 0, rect);
    if (pose.amount > .10 && pose.moment != InkBlipMoment.rolling) {
      _expression(tinted);
    } else if (texture == null) {
      line(const Offset(.025, .025), const Offset(.112, .031), ink, .021);
    }
    if (tinted) {
      const d = Offset(.18, .21);
      polygon([
        d - const Offset(0, .082),
        d + const Offset(.068, 0),
        d + const Offset(0, .082),
        d - const Offset(.068, 0),
      ], cream);
    }
  }

  void _expression(bool tinted) {
    // Lift a clean strip of cheek from the same print to cover the resting smile.
    final image = texture;
    if (image != null) {
      final x = tinted ? 128.0 : 0.0;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(x + 62, 78, 35, 13),
        const Rect.fromLTRB(-.009, -.002, .168, .056),
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    const mouth = Offset(.081, .029);
    switch (pose.moment) {
      case InkBlipMoment.stunned:
      case InkBlipMoment.hit:
        final teeth = RRect.fromRectAndRadius(
          Rect.fromCenter(center: mouth, width: .144, height: .061),
          const Radius.circular(.021),
        );
        canvas.drawRRect(teeth, Paint()..color = ink);
        canvas.drawRRect(teeth.deflate(.014), Paint()..color = cream);
        line(const Offset(.073, .015), const Offset(.084, .043), ink, .011);
        if (pose.moment == InkBlipMoment.stunned) {
          _spark(const Offset(.031, -.133), .056);
          _spark(const Offset(.177, -.147), .052);
        } else {
          line(const Offset(-.10, -.22), const Offset(.007, -.176), ink, .032);
          line(const Offset(.115, -.188), const Offset(.178, -.226), ink, .028);
        }
      case InkBlipMoment.pickup:
        final grin = Path()
          ..moveTo(-.014, .006)
          ..quadraticBezierTo(.077, .029, .166, -.011)
          ..cubicTo(.143, .122, .014, .112, -.014, .006)
          ..close();
        canvas.drawPath(grin, Paint()..color = ink);
        line(const Offset(.036, .061), const Offset(.088, .064), coral, .020);
        _spark(const Offset(-.27, -.205), .092);
      default:
        final gasp = Rect.fromCenter(center: mouth, width: .080, height: .112);
        canvas.drawOval(gasp, Paint()..color = ink);
        canvas.drawOval(
          Rect.fromCenter(
            center: const Offset(.083, .056),
            width: .045,
            height: .026,
          ),
          Paint()..color = coral,
        );
    }
  }

  void _spark(Offset p, double radius) {
    for (final (r, color) in [(radius, ink), (radius * .70, honey)]) {
      polygon([
        for (var i = 0; i < 8; i++)
          p + Offset.fromDirection(i * pi / 4, i.isEven ? r : r * .32),
      ], color);
    }
  }
}

/// One closed contour for the ink and pigment, including during the reveal.
class SundayInkStarPainter extends CustomPainter {
  const SundayInkStarPainter(this.fill);
  final double fill;

  static final _star = Path()
    ..addPolygon(const [
      Offset(23, 3.5),
      Offset(28.6, 16),
      Offset(42.1, 17.6),
      Offset(32, 27),
      Offset(34.6, 40.5),
      Offset(23, 33.6),
      Offset(11.4, 40.5),
      Offset(14, 27),
      Offset(3.9, 17.6),
      Offset(17.4, 16),
    ], true);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 46, size.height / 46);
    canvas.drawPath(
      _star,
      Paint()..color = SundayInkPaint.honey.withValues(alpha: fill),
    );
    canvas.drawPath(
      _star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.35
        ..strokeJoin = StrokeJoin.round
        ..color = SundayInkPaint.ink.withValues(alpha: .56 + .44 * fill),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(SundayInkStarPainter oldDelegate) =>
      oldDelegate.fill != fill;
}
