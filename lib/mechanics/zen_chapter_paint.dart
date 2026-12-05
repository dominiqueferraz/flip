import 'dart:math' show pi, min;
import 'dart:ui';

import '../art.dart';
import '../chapter_mechanic.dart';
import '../zen_paint.dart';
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
  final ZenPaint pieces;
  final SceneArt art;
  Canvas get canvas => pieces.canvas;
  Color get pigment =>
      art.studio ? pieces.pigment : art.setting?.pigment ?? art.ink;

  void draw(Run run, double fraction) {
    for (final piece in run.mechanic.pieces) {
      switch (piece) {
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
          _ginkgo(wings, run);
      }
    }
  }

  static const _fruitBounds = Rect.fromLTRB(-.36, -.31, .36, .31);

  BotanicalPiece _fruitPiece(BrickFace face) => switch (face) {
    BrickFace.fresh => BotanicalPiece.persimmon,
    BrickFace.needsHorizontal => BotanicalPiece.sideSplit,
    BrickFace.needsVertical => BotanicalPiece.verticalSplit,
  };

  void _persimmons(Masonry fruit, Run run, double fraction) {
    final target = run.targetCell;
    if (fraction >= .5 && fruit.blocks(target, run.beat + 1)) {
      final face = fruit.bricks[target]!;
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
        final across = face == BrickFace.needsHorizontal;
        for (final side in [-1.0, 1.0]) {
          final direction = across ? Offset(side, 0) : Offset(0, side);
          canvas.save();
          canvas.translate(p.dx, p.dy + .12 * t * t);
          canvas.translate(direction.dx * .22 * t, direction.dy * .22 * t);
          canvas.clipRect(
            _fruitBounds.shift(
              direction *
                  .5 *
                  (across ? _fruitBounds.width : _fruitBounds.height),
            ),
          );
          pieces.specimen(_fruitPiece(face), _fruitBounds, opacity: 1 - t);
          canvas.restore();
        }
      }
    }
    for (final entry in fruit.bricks.entries) {
      pieces.specimen(
        _fruitPiece(entry.value),
        _fruitBounds.shift(pieces.view.center(entry.key)),
      );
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
        canvas.save();
        canvas.translate(p.dx, p.dy);
        canvas.rotate(axis.direction);
        if (next != p) {
          final stem = i == 0 ? const Offset(.31, .10) : Offset.zero;
          canvas.drawLine(
            stem,
            Offset(axis.distance, 0),
            _stroke(pigment.withValues(alpha: .78), .026),
          );
        }
        if (i == 0) {
          pieces.specimen(
            BotanicalPiece.kelpCurl,
            const Rect.fromLTRB(-.34, -.23, .36, .23),
          );
        } else {
          if (lead && pieces.motion) {
            canvas.scale(1 - .58 * fraction, 1 - .58 * fraction);
          }
          pieces.specimen(
            lead ? BotanicalPiece.looseningKelp : BotanicalPiece.kelp,
            const Rect.fromLTRB(-.38, -.17, .38, .17),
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
        pieces.specimen(
          solid ? BotanicalPiece.bamboo : BotanicalPiece.openBamboo,
          Rect.fromCenter(
            center: p + Offset(x, 0),
            width: entry.value ? .24 : .38,
            height: .64,
          ),
        );
      }
    }
    for (final cell in bamboo.switches) {
      pieces.specimen(
        BotanicalPiece.rainPool,
        const Rect.fromLTRB(
          -.36,
          -.22,
          .36,
          .22,
        ).shift(pieces.view.center(cell)),
      );
    }
  }

  void _maple(Freight seeds, Run run, double fraction) {
    const printBounds = Rect.fromLTRB(-.36, -.30, .36, .30);
    final inTransit =
        pieces.motion && run.beat == seeds.pushBeat && fraction < 1 / 3;
    for (final cell in seeds.sockets) {
      final seated =
          seeds.crates.contains(cell) && !(inTransit && cell == seeds.pushedTo);
      pieces.specimen(
        seated ? BotanicalPiece.seatedSamaras : BotanicalPiece.leafPrint,
        printBounds.shift(pieces.view.center(cell)),
      );
    }
    for (final seed in seeds.crates) {
      var p = pieces.view.center(seed);
      if (inTransit && seed == seeds.pushedTo) {
        p = Offset.lerp(
          pieces.view.center(seeds.pushedFrom!),
          p,
          fraction * 3,
        )!;
      } else if (seeds.sockets.contains(seed)) {
        continue;
      }
      pieces.specimen(
        BotanicalPiece.samaras,
        const Rect.fromLTRB(-.31, -.25, .31, .25).shift(p),
      );
    }
  }

  void _poppies(Furnace flowers, int beat, double fraction) {
    const marker = Color(0xffffedc1);
    final dial = art.studio ? const Color(0xffa77f54) : const Color(0xffc1d4cf);
    for (final entry in flowers.vents.entries) {
      final vent = entry.value, p = pieces.view.center(entry.key);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      if (vent.fires(beat)) {
        pieces.specimen(
          BotanicalPiece.flower,
          const Rect.fromLTRB(-.34, -.35, .34, .27),
        );
      } else if (vent.warns(beat)) {
        pieces.specimen(
          BotanicalPiece.openingBud,
          const Rect.fromLTRB(-.20, -.29, .20, .27),
        );
      } else {
        pieces.specimen(
          BotanicalPiece.bud,
          const Rect.fromLTRB(-.12, -.22, .12, .23),
        );
      }
      final time = beat + (pieces.motion ? fraction : 0.0);
      final angle = pi * ((time + vent.phase) % vent.period) / vent.period;
      canvas.drawArc(
        const Rect.fromLTRB(-.32, -.32, .32, .32),
        0,
        pi,
        false,
        _stroke(
          art.studio ? dial : dial.withValues(alpha: .5),
          art.studio ? .028 : .018,
        ),
      );
      final point = Offset.fromDirection(angle, .32);
      canvas.drawCircle(point, art.studio ? .046 : .036, _fill(marker));
      if (art.studio) {
        canvas.drawArc(
          Rect.fromCircle(center: point, radius: .046),
          0,
          pi,
          true,
          _fill(const Color(0xff354450)),
        );
      }
      canvas.restore();
    }
  }

  void _ginkgo(Clockwork wings, Run run) {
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
          canvas.drawCircle(dew, art.studio ? .053 : .041, _fill(pigment));
          if (art.studio) {
            canvas.drawArc(
              Rect.fromCircle(center: dew, radius: .053),
              pi,
              pi,
              true,
              _fill(const Color(0xffffde9e)),
            );
          }
        } else {
          canvas.drawCircle(
            dew,
            art.studio ? .044 : .032,
            _stroke(
              art.studio ? const Color(0xffb88b57) : pigment,
              art.studio ? .023 : .017,
            ),
          );
        }
      }
      canvas.rotate(clock.backslash(run.beat) ? pi / 4 : -pi / 4);
      final reach = radius * .84;
      for (final side in [-1.0, 1.0]) {
        canvas.save();
        canvas.scale(side, side);
        pieces.specimen(
          BotanicalPiece.ginkgo,
          Rect.fromLTRB(0, -reach * .44, reach, reach * .44),
        );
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
  for (final piece in run.mechanic.pieces) {
    yield* _zenLandmarks(piece, run.beat);
  }
}

Iterable<(Cell, String)> _zenLandmarks(ChapterMechanic piece, int beat) sync* {
  switch (piece) {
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
          v.fires(beat)
              ? 'Open poppy, dangerous'
              : v.warns(beat)
              ? 'Swollen poppy bud, opens next beat'
              : 'Closed poppy bud, safe',
        );
      }
    case Clockwork wings:
      for (final entry in wings.clocks.entries) {
        final w = entry.value, n = w.remaining(beat);
        yield (
          entry.key,
          'Ginkgo leaves, ${w.backslash(beat) ? "backslash" : "slash"}, turn in $n ${n == 1 ? "beat" : "beats"}',
        );
      }
    default:
      yield* piece.landmarks(beat);
  }
}
