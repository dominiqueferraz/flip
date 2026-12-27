import 'dart:math' as math;
import 'dart:ui';

import '../art.dart';
import '../board_viewport.dart';
import '../rules.dart';
import '../studio_tiles.dart';
import '../timed_paint.dart';

/// Row-major order of the approved mechanic strips in both edition atlases.
enum StudioPiece {
  needles,
  emitter,
  inlet,
  outlet,
  inversion,
  shaft,
  floor,
  gap,
  coat,
  rim,
  quietStamp,
  activeStamp,
}

class StudioPaint {
  StudioPaint(this.canvas, this.art, this.texture, this.view);
  final Canvas canvas;
  final SceneArt art;
  final Image? texture;
  final BoardViewport view;

  void _piece(
    StudioPiece piece,
    Offset p, {
    double side = .73,
    double angle = 0,
  }) {
    final image = texture;
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(angle);
    if (piece == StudioPiece.emitter && (art.timed || art.insane)) {
      // The race and multi-ball atlases do not include studio sprites.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: side * .52, height: side),
          const Radius.circular(.045),
        ),
        Paint()..color = art.ink,
      );
      canvas.drawCircle(
        Offset(side * .17, 0),
        side * .13,
        Paint()..color = art.paper,
      );
    } else if (image != null) {
      final row = art.parade ? 2 : 7;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(
          (piece.index % 6) * 128.0 + 2,
          (row + piece.index ~/ 6) * 128.0 + 2,
          124,
          124,
        ),
        Rect.fromCenter(center: Offset.zero, width: side, height: side),
        Paint()..filterQuality = FilterQuality.medium,
      );
    } else {
      // The board remains readable during the first asynchronous atlas decode.
      final mark = switch (piece) {
        StudioPiece.needles => '⋀',
        StudioPiece.emitter => '▰',
        StudioPiece.inlet => '▣',
        StudioPiece.outlet => '▤',
        StudioPiece.inversion => '↻',
        StudioPiece.shaft => '↓',
        StudioPiece.floor => '◩',
        StudioPiece.gap => '▧',
        StudioPiece.coat => '♦',
        StudioPiece.rim => '○',
        StudioPiece.quietStamp => '▭',
        StudioPiece.activeStamp => '➜',
      };
      final text =
          (ParagraphBuilder(ParagraphStyle(fontSize: side * 96))
                ..pushStyle(TextStyle(color: art.ink))
                ..addText(mark))
              .build()
            ..layout(ParagraphConstraints(width: side * 160));
      canvas.scale(.01);
      canvas.drawParagraph(
        text,
        Offset(-text.maxIntrinsicWidth / 2, -text.height / 2),
      );
      text.dispose();
    }
    canvas.restore();
  }

  void board(Run run) {
    final studio = run.level.studio;
    for (final cell in studio.paper) {
      _piece(
        run.collapsed.contains(cell) ? StudioPiece.gap : StudioPiece.floor,
        view.center(cell),
      );
    }
    for (final passage in studio.passages.entries) {
      _piece(StudioPiece.inlet, view.center(passage.key));
      _piece(StudioPiece.outlet, view.center(passage.value));
    }
    for (final cell in studio.rings) {
      _piece(StudioPiece.inversion, view.center(cell));
    }
    for (final cell in studio.shafts) {
      _piece(
        StudioPiece.shaft,
        view.center(cell),
        angle: run.inverted ? math.pi : 0,
      );
    }
    // The heading previews what will happen on the next arrival.
    for (final entry in studio.stamps.entries) {
      final stamp = entry.value, active = stamp.fires(run.beat + 1);
      _piece(
        active ? StudioPiece.activeStamp : StudioPiece.quietStamp,
        view.center(entry.key),
        angle: math.atan2(stamp.direction.y, stamp.direction.x),
      );
    }
    for (final cell in studio.needles) {
      final center = view.center(cell);
      if (art.timed && texture != null) {
        TimedPiece.spikes.paint(
          canvas,
          texture!,
          Rect.fromCenter(center: center, width: .79, height: .62),
        );
      } else {
        _piece(StudioPiece.needles, center);
      }
    }
    for (final cell in studio.shields) {
      if (!run.usedShields.contains(cell)) {
        _piece(StudioPiece.coat, view.center(cell));
      }
    }
  }

  void beams(Run run) {
    // A warning becomes solid on the beat that checks the occupied cell.
    for (final beam in run.level.studio.beams) {
      _beam(beam, run.beat);
    }
  }

  void _beam(PulseBeam beam, int beat) {
    final a = view.center(beam.a), b = view.center(beam.b);
    final delta = b - a, vertical = delta.dy != 0;
    final unit = delta.distance == 0
        ? const Offset(1, 0)
        : delta / delta.distance;
    // Emitters sit just inside the far edges. The entire end cell is hazardous.
    final inset = vertical ? math.min(.35, view.rowPitch * .35) : .35;
    final start = a - unit * inset, end = b + unit * inset;
    final distance = (end - start).distance;
    canvas.save();
    canvas.translate(start.dx, start.dy);
    canvas.rotate(unit.direction);
    const width = .062;
    final paint = Paint()
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..shader = Gradient.linear(
        const Offset(0, -width / 2),
        const Offset(0, width / 2),
        art.parade
            ? const [Color(0xffb45664), Color(0xff52213e)]
            : const [Color(0xffecd299), Color(0xff543b29)],
      );
    final from = distance < .9 ? .10 : .14, to = distance - from;
    if (beam.fires(beat)) {
      canvas.drawLine(Offset(from, 0), Offset(to, 0), paint);
    } else if (beam.warns(beat)) {
      for (double x = from; x < to; x += .28) {
        canvas.drawLine(Offset(x, 0), Offset(math.min(to, x + .155), 0), paint);
      }
    } else {
      for (double x = from; x <= to; x += .18) {
        canvas.drawCircle(Offset(x, 0), width * .58, paint);
      }
    }
    _piece(StudioPiece.emitter, Offset.zero, side: .30);
    _piece(StudioPiece.emitter, Offset(distance, 0), side: .30, angle: math.pi);
    canvas.restore();
  }

  void protectedRim(Offset p) {
    // Keep the open center of the protective band clear of the moving bead.
    // Both atlases use the complete sprite's original aspect ratio.
    canvas.save();
    canvas.translate(p.dx, p.dy);
    if (art.parade) canvas.scale(1.0, 1.9);
    _piece(StudioPiece.rim, Offset.zero, side: art.parade ? .82 : .67);
    canvas.restore();
  }
}
