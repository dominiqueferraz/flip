import 'dart:math';
import 'dart:ui';

import 'art.dart';
import 'board_paint.dart';
import 'board_viewport.dart';
import 'rules.dart';
import 'sunday_ink_paint.dart';
import 'zen_paint.dart';

/// Each timed group supplies one strip with these seven physical pieces.
enum TimedPiece {
  ball,
  mirror,
  block,
  spikes,
  dock,
  well,
  glass;

  void paint(Canvas canvas, Image strip, Rect bounds) {
    canvas.drawImageRect(
      strip,
      Rect.fromLTWH(index * 160.0 + 2, 2, 156, 156),
      bounds,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }
}

mixin _TimedSurfaces on BoardPaint {
  Image get strip;
  SceneArt get art;

  @override
  void wall(Offset p) => TimedPiece.block.paint(
    canvas,
    strip,
    Rect.fromCenter(
      center: p,
      width: .89,
      height: min(.89, view.rowPitch - .07),
    ),
  );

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
    final angle = backslash ? pi / 4 : -pi / 4;
    final turning = motion && flipAge >= 0 && flipAge < .5;
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: clearance)),
    );
    canvas.rotate(turning ? angle * (1 - 2 * pow(1 - 2 * flipAge, 2)) : angle);
    TimedPiece.mirror.paint(
      canvas,
      strip,
      Rect.fromCenter(
        center: Offset.zero,
        width: 2 * reach * sqrt2,
        height: .26,
      ),
    );
    canvas.restore();
  }

  @override
  void sourceSurface(Path hood, Rect mouth) {
    TimedPiece.dock.paint(
      canvas,
      strip,
      Rect.fromLTRB(-.43, mouth.top - .025, .10, mouth.bottom + .025),
    );
  }

  @override
  void exit(Offset p, bool open) {
    TimedPiece.well.paint(
      canvas,
      strip,
      Rect.fromCenter(center: p, width: .92, height: .46),
    );
    if (open) return;
    final mouth = wellMouth(p);
    canvas.save();
    canvas.clipPath(Path()..addOval(mouth));
    for (final x in [-.23, 0.0, .23]) {
      canvas.drawLine(
        p + Offset(x - .06, -.21),
        p + Offset(x + .06, .21),
        Paint()
          ..color = art.paper
          ..strokeWidth = .065,
      );
    }
    canvas.restore();
  }

  @override
  void glass(Offset p, double impact) {
    final bounds = Rect.fromCenter(
      center: p,
      width: .82,
      height: min(.82, view.rowPitch - .06),
    );
    final ink = art.setting!.pigment;
    canvas.drawRect(
      bounds.deflate(.022),
      Paint()..color = ink.withValues(alpha: .19),
    );
    TimedPiece.glass.paint(canvas, strip, bounds);
    canvas.drawRect(
      bounds.deflate(.022),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .032
        ..color = ink,
    );
    final shine = Paint()
      ..color = const Color(0xddfffaf0)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = .037;
    canvas.drawLine(
      p + const Offset(-.28, -.04),
      p + const Offset(-.055, -.265),
      shine,
    );
    canvas.drawLine(
      p + const Offset(-.23, .06),
      p + const Offset(-.10, -.07),
      shine,
    );
    // The final group's clock glazing and registration glass carry scale marks.
    if (art.chapter == 'timed-daybreak') {
      for (var i = 0; i < 4; i++) {
        final x = p.dx + .035 + i * .075;
        canvas.drawLine(
          Offset(x, bounds.bottom - .04),
          Offset(x, bounds.bottom - (i.isEven ? .13 : .095)),
          Paint()
            ..color = ink
            ..strokeWidth = .026,
        );
      }
    }
    if (impact <= 0) return;
    for (final offset in [
      const Offset(-.35, -.17),
      const Offset(.24, -.36),
      const Offset(.09, .35),
    ]) {
      final elbow = p + offset * .45 + const Offset(.045, -.025);
      canvas.drawPath(
        Path()
          ..moveTo(p.dx, p.dy)
          ..lineTo(elbow.dx, elbow.dy)
          ..lineTo(
            elbow.dx + (p.dx + offset.dx - elbow.dx) * impact,
            elbow.dy + (p.dy + offset.dy - elbow.dy) * impact,
          ),
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = .032,
      );
    }
  }
}

class TimedInkPaint extends SundayInkPaint with _TimedSurfaces {
  TimedInkPaint(
    Canvas canvas,
    SceneArt art,
    this.strip,
    bool motion,
    BoardViewport view,
    InkBlipPose pose,
  ) : super(canvas, art, null, motion, view, pose);
  @override
  final Image strip;

  @override
  void drawBlip(Rect rect, bool tinted) {
    TimedPiece.ball.paint(canvas, strip, rect);
    if (pose.moment == InkBlipMoment.stunned ||
        (pose.moment == InkBlipMoment.hit && pose.amount > .24)) {
      for (final angle in [-1.95, -1.4, -.85]) {
        line(
          Offset.fromDirection(angle, .31),
          Offset.fromDirection(angle, .41),
          SundayInkPaint.ink,
          .028,
        );
      }
    }
  }
}

class TimedZenPaint extends ZenPaint with _TimedSurfaces {
  TimedZenPaint(
    Canvas canvas,
    SceneArt art,
    this.strip,
    bool motion,
    BoardViewport view,
  ) : super(canvas, art, null, motion, view);
  @override
  final Image strip;

  @override
  void bead(Offset p, bool violet) => TimedPiece.ball.paint(
    canvas,
    strip,
    Rect.fromCircle(center: p, radius: .265),
  );

  @override
  void wake(List<Run> history, List<Run> route, double fraction) {
    if (!motion) return;
    final beats = [...history, ...route.take(2)];
    final end = history.length + (route.length > 1 ? fraction : 0.0);
    final start = max(0.0, end - 1.1);
    for (var i = start.floor(); i < end.ceil(); i++) {
      for (final (a, b, _, t) in spans(
        beats[i],
        beats[i + 1],
        max(0.0, start - i),
        min(1.0, end - i),
      )) {
        final strength = ((i + t - start) / 1.1).clamp(0.0, 1.0);
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = pigment.withValues(alpha: .33 * strength)
            ..strokeCap = StrokeCap.round
            ..strokeWidth = .095 * strength,
        );
      }
    }
  }
}
