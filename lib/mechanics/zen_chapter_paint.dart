import 'dart:math' show pi, min;
import 'dart:ui';

import '../art.dart';
import '../board_paint.dart';
import '../levels.dart';
import '../rules.dart';
import 'clockwork.dart';
import 'fault_lines.dart';
import 'freight.dart';
import 'furnace.dart';
import 'masonry.dart';
import 'switchboard.dart';

Paint _fill(Color color) => Paint()..color = color;
Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..strokeWidth = width;

class ZenChapterPaint {
  ZenChapterPaint(this.pieces, this.art);
  final BoardPaint pieces;
  final SceneArt art;
  Canvas get canvas => pieces.canvas;
  Color get pigment => art.setting?.pigment ?? art.ink;

  void draw(Run run, double fraction) {
    switch (run.mechanic) {
      case Masonry fruit:
        _persimmons(fruit, run, fraction);
      case FaultLines kelp:
        _kelp(kelp, fraction);
      case Switchboard bamboo:
        _bamboo(bamboo);
      case Freight seeds:
        _maple(seeds, run, fraction);
      case Furnace flowers:
        _poppies(flowers, run.beat, fraction);
      case Clockwork wings:
        _cicadas(wings, run);
    }
  }

  void _persimmons(Masonry fruit, Run run, double fraction) {
    final target = run.targetCell;
    if (fraction >= .5 && fruit.blocks(target, run.beat + 1)) {
      fruit = fruit.advance(
        run.position,
        target,
        run.direction,
        run.beat + 1,
        true,
      );
      if (pieces.motion && !fruit.bricks.containsKey(target)) {
        final p = pieces.view.center(target);
        final t = (fraction - .5) * 2;
        for (final side in [-1.0, 1.0]) {
          final r = Rect.fromCenter(
            center: p + Offset(side * (.12 + .18 * t), .18 * t * t),
            width: .26,
            height: .38,
          );
          canvas.drawArc(
            r,
            side < 0 ? pi / 2 : -pi / 2,
            pi,
            true,
            _fill(pigment.withValues(alpha: 1 - t)),
          );
        }
      }
    }
    for (final entry in fruit.bricks.entries) {
      final p = pieces.view.center(entry.key);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      final body = Path()
        ..moveTo(-.03, -.21)
        ..cubicTo(-.48, -.34, -.42, .27, -.05, .30)
        ..cubicTo(.24, .36, .49, -.12, .27, -.22)
        ..quadraticBezierTo(.14, -.27, -.03, -.21)
        ..close();
      canvas.drawPath(body, _fill(const Color(0xffcb6137)));
      canvas.drawPath(body, _stroke(pigment, .032));
      canvas.drawPath(
        Path()
          ..moveTo(-.23, -.24)
          ..quadraticBezierTo(-.09, -.31, .01, -.24)
          ..lineTo(.16, -.32)
          ..lineTo(.12, -.22)
          ..lineTo(.23, -.16)
          ..lineTo(.02, -.19)
          ..lineTo(-.12, -.10)
          ..lineTo(-.10, -.21)
          ..close(),
        _fill(const Color(0xff495938)),
      );
      if (entry.value != BrickFace.fresh) {
        if (entry.value == BrickFace.needsVertical) canvas.rotate(pi / 2);
        canvas.drawPath(
          Path()
            ..moveTo(.01, -.21)
            ..lineTo(-.06, -.06)
            ..lineTo(.045, .07)
            ..lineTo(-.035, .235),
          _stroke(art.paper, .042),
        );
        for (final side in [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(.28 * side, -.053)
              ..lineTo(.20 * side, 0)
              ..lineTo(.28 * side, .053),
            _stroke(art.paper, .032),
          );
        }
      } else {
        canvas.drawArc(
          const Rect.fromLTRB(-.275, -.18, -.01, .20),
          pi + .22,
          .75,
          false,
          _stroke(art.paper, .035),
        );
      }
      canvas.restore();
    }
  }

  void _kelp(FaultLines kelp, double fraction) {
    for (final (s, strand) in kelp.seams.indexed) {
      final first = kelp.cleared[s];
      for (var i = first; i < strand.length; i++) {
        final p = pieces.view.center(strand[i]);
        final lead = i == first && first > 0;
        final next = i + 1 < strand.length
            ? pieces.view.center(strand[i + 1])
            : p;
        final axis = next != p
            ? next - p
            : i > 0
            ? p - pieces.view.center(strand[i - 1])
            : const Offset(1, 0);
        if (next != p) canvas.drawLine(p, next, _stroke(pigment, .039));
        canvas.save();
        canvas.translate(p.dx, p.dy);
        canvas.rotate(axis.direction);
        if (i == 0) {
          final curl = Path()
            ..moveTo(.35, .015)
            ..cubicTo(.14, .13, .16, .31, -.05, .28)
            ..cubicTo(-.39, .25, -.40, -.21, -.09, -.23)
            ..cubicTo(.19, -.25, .23, .11, -.03, .12)
            ..quadraticBezierTo(-.15, .11, -.12, -.014);
          canvas.drawPath(curl, _stroke(pigment, .094));
          canvas.drawCircle(const Offset(-.12, -.014), .053, _fill(art.paper));
        } else {
          if (lead && pieces.motion) {
            canvas.scale(1 - .58 * fraction, 1 - .58 * fraction);
          }
          final leaf = Path()
            ..moveTo(-.37, 0)
            ..cubicTo(-.20, -.34, -.02, -.085, .30, -.21)
            ..quadraticBezierTo(.35, .025, .085, .10)
            ..quadraticBezierTo(-.15, .24, -.37, 0)
            ..close();
          canvas.drawPath(
            leaf,
            _fill(lead ? const Color(0xffad742d) : pigment),
          );
          canvas.drawPath(
            Path()
              ..moveTo(-.29, .012)
              ..quadraticBezierTo(-.03, .02, .20, -.13),
            _stroke(art.paper, .026),
          );
        }
        canvas.restore();
      }
    }
  }

  void _bamboo(Switchboard bamboo) {
    for (final entry in bamboo.walls.entries) {
      final p = pieces.view.center(entry.key);
      final solid = entry.value == bamboo.switched;
      final stalks = entry.value ? [-.12, .12] : [0.0];
      for (final x in stalks) {
        final a = p + Offset(x - .055, .29), b = p + Offset(x + .055, -.29);
        final radius = entry.value ? .065 : .087;
        canvas.drawLine(a, b, _stroke(pigment, 2 * radius));
        if (!solid) {
          canvas.drawLine(a, b, _stroke(art.paper, 2 * radius - .038));
        }
        for (final f in [.28, .69]) {
          final node = Offset.lerp(a, b, f)!;
          canvas.drawLine(
            node - Offset(radius, .012),
            node + Offset(radius, .012),
            _stroke(solid ? art.paper : pigment, .024),
          );
        }
      }
      if (solid) {
        canvas.drawPath(
          Path()
            ..moveTo(p.dx + .045, p.dy - .06)
            ..relativeQuadraticBezierTo(.10, -.21, .29, -.16)
            ..relativeQuadraticBezierTo(-.10, .13, -.29, .16),
          _fill(pigment),
        );
      }
    }
    for (final cell in bamboo.switches) {
      final p = pieces.view.center(cell);
      final pond = Rect.fromCenter(
        center: p + const Offset(0, .075),
        width: .70,
        height: .30,
      );
      canvas.drawOval(pond, _fill(const Color(0xffb3cfbe)));
      canvas.drawOval(pond, _stroke(pigment, .03));
      canvas.drawOval(pond.deflate(.085), _stroke(pigment, .027));
      final drop = Path()
        ..moveTo(p.dx, p.dy - .34)
        ..relativeQuadraticBezierTo(-.20, .28, -.045, .33)
        ..relativeQuadraticBezierTo(.25, .055, .045, -.33)
        ..close();
      canvas.drawPath(drop, _fill(pigment));
    }
  }

  void _maple(Freight seeds, Run run, double fraction) {
    for (final socket in seeds.sockets) {
      final p = pieces.view.center(socket);
      final imprint = Path()
        ..moveTo(p.dx - .37, p.dy + .25)
        ..relativeQuadraticBezierTo(-.02, -.40, .63, -.53)
        ..relativeQuadraticBezierTo(.18, .34, -.63, .53)
        ..close();
      canvas.drawPath(imprint, _fill(art.goal.withValues(alpha: .12)));
      canvas.drawPath(imprint, _stroke(art.goal, .036));
      canvas.drawLine(
        p - const Offset(.18, -.11),
        p + const Offset(.17, -.13),
        _stroke(art.goal, .025),
      );
    }
    for (final seed in seeds.crates) {
      var p = pieces.view.center(seed);
      if (pieces.motion &&
          seed == seeds.pushedTo &&
          run.beat == seeds.pushBeat) {
        p = Offset.lerp(
          pieces.view.center(seeds.pushedFrom!),
          p,
          (fraction * 3).clamp(0.0, 1.0),
        )!;
      }
      canvas.save();
      canvas.translate(p.dx, p.dy);
      for (final side in [-1.0, 1.0]) {
        canvas.save();
        canvas.scale(side, 1);
        final wing = Path()
          ..moveTo(.025, .12)
          ..cubicTo(.28, .13, .43, -.23, .32, -.31)
          ..cubicTo(.15, -.25, .06, -.08, .025, .12)
          ..close();
        canvas.drawPath(wing, _fill(const Color(0xffda9f65)));
        canvas.drawPath(wing, _stroke(pigment, .035));
        canvas.drawLine(
          const Offset(.065, .07),
          const Offset(.26, -.18),
          _stroke(pigment, .023),
        );
        canvas.drawCircle(const Offset(.045, .14), .078, _fill(pigment));
        canvas.restore();
      }
      if (seeds.sockets.contains(seed)) {
        canvas.drawCircle(const Offset(.15, .17), .103, _fill(art.goal));
        canvas.drawPath(
          Path()
            ..moveTo(.09, .17)
            ..lineTo(.135, .21)
            ..lineTo(.21, .12),
          _stroke(art.paper, .032),
        );
      }
      canvas.restore();
    }
  }

  void _poppies(Furnace flowers, int beat, double fraction) {
    const petal = Color(0xffed705f),
        pale = Color(0xffffdac0),
        sage = Color(0xffc1d29d);
    for (final entry in flowers.vents.entries) {
      final vent = entry.value, p = pieces.view.center(entry.key);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.drawPath(
        Path()
          ..moveTo(-.10, .32)
          ..quadraticBezierTo(.10, .15, 0, -.02),
        _stroke(sage, .034),
      );
      if (vent.fires(beat)) {
        for (var i = 0; i < 5; i++) {
          canvas.save();
          canvas.rotate(i * 2 * pi / 5);
          final lobe = Path()
            ..moveTo(0, 0)
            ..cubicTo(-.28, -.08, -.25, -.39, -.05, -.32)
            ..cubicTo(.12, -.42, .27, -.14, 0, 0)
            ..close();
          canvas.drawPath(lobe, _fill(petal));
          canvas.drawPath(lobe, _stroke(pale, .019));
          canvas.restore();
        }
        canvas.drawCircle(Offset.zero, .086, _fill(art.paper));
        canvas.drawCircle(Offset.zero, .04, _fill(pale));
      } else if (vent.warns(beat)) {
        canvas.drawOval(
          const Rect.fromLTRB(-.20, -.28, .20, .18),
          _fill(petal),
        );
        canvas.drawPath(
          Path()
            ..moveTo(-.07, .16)
            ..quadraticBezierTo(-.12, .01, -.07, -.16)
            ..lineTo(0, -.09)
            ..lineTo(.085, -.22)
            ..quadraticBezierTo(.14, .02, .07, .16),
          _stroke(pale, .037),
        );
        for (final side in [-1.0, 1.0]) {
          canvas.drawLine(
            Offset(side * .24, -.15),
            Offset(side * .31, -.19),
            _stroke(pale, .032),
          );
        }
      } else {
        canvas.drawOval(const Rect.fromLTRB(-.10, -.24, .10, .09), _fill(sage));
        canvas.drawLine(
          const Offset(-.042, -.16),
          const Offset(.025, .04),
          _stroke(art.paper, .025),
        );
      }
      final time = beat + (pieces.motion ? fraction : 0.0);
      final angle = pi * ((time + vent.phase) % vent.period) / vent.period;
      canvas.drawArc(
        const Rect.fromLTRB(-.32, -.32, .32, .32),
        0,
        pi,
        false,
        _stroke(sage.withValues(alpha: .5), .018),
      );
      canvas.drawCircle(Offset.fromDirection(angle, .32), .036, _fill(pale));
      canvas.restore();
    }
  }

  void _cicadas(Clockwork wings, Run run) {
    for (final entry in wings.clocks.entries) {
      final clock = entry.value, p = pieces.view.center(entry.key);
      final radius = min(
        .405,
        pieces.view.mirrorClearance(run.level, entry.key),
      );
      final remaining = clock.remaining(run.beat);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      for (var i = 0; i < clock.every; i++) {
        final angle = -pi / 2 + 2 * pi * i / clock.every;
        final dew = Offset.fromDirection(angle, radius);
        if (i < remaining) {
          canvas.drawCircle(dew, .041, _fill(pigment));
        } else {
          canvas.drawCircle(dew, .032, _stroke(pigment, .017));
        }
      }
      canvas.rotate(clock.backslash(run.beat) ? pi / 4 : -pi / 4);
      final reach = radius * .84;
      for (final side in [-1.0, 1.0]) {
        canvas.save();
        canvas.scale(side, side);
        final wing = Path()
          ..moveTo(0, 0)
          ..cubicTo(reach * .4, -.13, reach * 1.05, -.15, reach, -.02)
          ..quadraticBezierTo(reach * .90, .11, 0, 0)
          ..close();
        canvas.drawPath(wing, _fill(const Color(0xffbed0a1)));
        canvas.drawPath(wing, _stroke(pigment, .031));
        canvas.drawLine(
          const Offset(.02, 0),
          Offset(reach * .94, -.02),
          _stroke(pigment, .025),
        );
        for (final f in [.42, .67]) {
          canvas.drawLine(
            Offset(reach * f, 0),
            Offset(reach * (f + .13), -.077),
            _stroke(pigment, .024),
          );
        }
        canvas.restore();
      }
      canvas.drawOval(
        const Rect.fromLTRB(-.067, -.041, .067, .041),
        _fill(pigment),
      );
      canvas.restore();
    }
  }
}

Iterable<(Cell, String)> chapterLandmarks(Run run, SceneArt art) sync* {
  if (art.parade) {
    yield* run.mechanic.landmarks(run.beat);
    return;
  }
  switch (run.mechanic) {
    case Masonry fruit:
      for (final entry in fruit.bricks.entries) {
        yield (
          entry.key,
          switch (entry.value) {
            BrickFace.fresh =>
              'Frosted persimmon, needs a horizontal and a vertical hit',
            BrickFace.needsHorizontal =>
              'Split persimmon, hit from either side',
            BrickFace.needsVertical =>
              'Split persimmon, hit from above or below',
          },
        );
      }
    case FaultLines kelp:
      for (final (s, strand) in kelp.seams.indexed) {
        for (var i = kelp.cleared[s]; i < strand.length; i++) {
          yield (
            strand[i],
            i == 0
                ? 'Curled kelp tip, strike to release the strand'
                : i == kelp.cleared[s]
                ? 'Kelp blade, releases next beat'
                : 'Kelp blade, closed',
          );
        }
      }
    case Switchboard bamboo:
      for (final cell in bamboo.switches) {
        yield (cell, 'Rain pool, cross to exchange the bamboo screens');
      }
      for (final entry in bamboo.walls.entries) {
        final name = entry.value ? 'Paired bamboo' : 'Single bamboo';
        yield (
          entry.key,
          '$name, ${entry.value == bamboo.switched ? "solid" : "open"}',
        );
      }
    case Freight seeds:
      for (final cell in seeds.sockets) {
        yield (
          cell,
          seeds.crates.contains(cell)
              ? 'Maple seed in its leaf impression'
              : 'Empty leaf impression',
        );
      }
      for (final seed in seeds.crates.where(
        (c) => !seeds.sockets.contains(c),
      )) {
        yield (seed, 'Loose maple seed');
      }
    case Furnace flowers:
      for (final entry in flowers.vents.entries) {
        final v = entry.value;
        yield (
          entry.key,
          v.fires(run.beat)
              ? 'Open poppy, dangerous'
              : v.warns(run.beat)
              ? 'Swollen poppy bud, opens next beat'
              : 'Closed poppy bud, safe',
        );
      }
    case Clockwork wings:
      for (final entry in wings.clocks.entries) {
        final w = entry.value, n = w.remaining(run.beat);
        yield (
          entry.key,
          'Cicada wings, ${w.backslash(run.beat) ? "backslash" : "slash"}, turn in $n ${n == 1 ? "beat" : "beats"}',
        );
      }
    default:
      yield* run.mechanic.landmarks(run.beat);
  }
}
