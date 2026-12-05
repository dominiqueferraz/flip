import 'dart:math';
import 'dart:ui';

import 'art.dart';
import 'board_paint.dart';
import 'board_viewport.dart';
import 'rules.dart';
import 'sunday_ink_paint.dart';
import 'zen_paint.dart';

const ballMarkNames = ['Dot', 'Stripe', 'Chevron'];

/// Cells in the reviewed four-column sprite atlas are padded squares.
mixin InsaneSurfaces on BoardPaint {
  SceneArt get art;
  Image? get sheet;
  int _ball = 0;

  void _stamp(int cell, Offset center, double size) {
    final image = sheet;
    if (image == null) return;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH((cell % 4) * 128.0, (cell ~/ 4) * 128.0, 128, 128),
      Rect.fromCenter(center: center, width: size, height: size),
      Paint()..filterQuality = FilterQuality.medium,
    );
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
    final angle = backslash ? pi / 4 : -pi / 4;
    final rotating = motion && flipAge >= 0 && flipAge < .5;
    final size = 2 * reach * sqrt2;
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: clearance)),
    );
    canvas.rotate(rotating ? angle * (1 - 2 * pow(1 - 2 * flipAge, 2)) : angle);
    if (sheet == null) {
      canvas.drawLine(
        Offset(-size / 2, 0),
        Offset(size / 2, 0),
        Paint()
          ..color = art.ink
          ..strokeWidth = .14,
      );
    } else {
      if (!art.parade) canvas.scale(1.0, 1.22);
      _stamp(4, Offset.zero, size);
    }
    canvas.restore();
  }

  @override
  void bit(Offset p, {bool? violet}) {
    if (sheet == null) {
      canvas.drawPath(
        Path()..addPolygon([
          p + const Offset(0, -.20),
          p + const Offset(.15, 0),
          p + const Offset(0, .20),
          p + const Offset(-.15, 0),
        ], true),
        Paint()..color = art.amber,
      );
    } else {
      _stamp(5, p, art.parade ? .45 : .59);
    }
  }

  @override
  void sourceSurface(Path hood, Rect mouth) {
    if (sheet == null) {
      canvas.drawPath(hood, Paint()..color = art.mirror);
      canvas.drawOval(mouth, Paint()..color = art.ink);
    } else {
      _stamp(3, const Offset(-.19, 0), .81);
    }
  }

  @override
  void exit(Offset p, bool open) {
    if (sheet == null) {
      canvas.drawOval(
        wellMouth(p),
        Paint()..color = open ? art.ink : art.mirror,
      );
    } else {
      _stamp(open ? 6 : 7, p, .96);
    }
  }

  @override
  void bead(Offset p, bool violet) {
    if (sheet == null) {
      // Stay identifiable while Flutter decodes the chapter artwork.
      canvas.drawCircle(p, .25, Paint()..color = art.ink);
      final mark = Paint()
        ..color = art.paper
        ..strokeWidth = .06
        ..strokeCap = StrokeCap.round;
      switch (_ball) {
        case 0:
          canvas.drawCircle(p, .082, mark);
        case 1:
          canvas.drawLine(
            p + const Offset(-.13, .13),
            p + const Offset(.13, -.13),
            mark,
          );
        case 2:
          canvas.drawPath(
            Path()
              ..moveTo(p.dx - .14, p.dy + .06)
              ..lineTo(p.dx, p.dy - .08)
              ..lineTo(p.dx + .14, p.dy + .06),
            mark..style = PaintingStyle.stroke,
          );
      }
    } else {
      _stamp(_ball, p, art.parade ? .56 : .67);
    }
  }

  @override
  void forecast(List<Run> route, double fraction) {
    final routeEdge = Paint()
      ..color = art.paper.withValues(alpha: .83)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = .075;
    for (var ball = 0; ball < route.first.balls.length; ball++) {
      final ink = Paint()
        ..color = art.parade
            ? art.ink.withValues(alpha: .50)
            : const Color(0xff263042)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = art.parade ? .031 : .043;
      for (var i = 0; i + 1 < route.length; i++) {
        final from = route[i], next = route[i + 1];
        if (from.balls[ball].docked) break;
        final start = i == 0 ? fraction : 0.0;
        final bouncing = next.balls[ball].bounced;
        final end = bouncing && start < .5 ? .5 : 1.0;
        final a = view.center(from.ballAt(ball, next, start));
        final b = view.center(from.ballAt(ball, next, end));
        if (!art.parade) canvas.drawLine(a, b, routeEdge);
        canvas.drawLine(a, b, ink);
        // One distinct dash pattern on each route complements the ball marks.
        for (var j = 0; j <= ball; j++) {
          final t = .40 + .16 * j;
          if (t >= start && t < end) {
            final p = view.center(from.ballAt(ball, next, t));
            if (!art.parade) canvas.drawCircle(p, .073, routeEdge);
            canvas.drawCircle(p, .052, ink);
          }
        }
        if (bouncing || next.balls[ball].docked) break;
      }
    }
  }

  @override
  void wake(List<Run> history, List<Run> route, double fraction) {
    if (!motion || route.length < 2) return;
    final run = route.first, next = route[1];
    for (var i = 0; i < run.balls.length; i++) {
      if (run.balls[i].docked) continue;
      for (var k = 1; k <= 3; k++) {
        final t = fraction - k * .10;
        if (t < 0 && history.isEmpty) break;
        final p = t < 0
            ? history.last.ballAt(i, run, 1 + t)
            : run.ballAt(i, next, t);
        canvas.drawCircle(
          view.center(p),
          .10 - k * .018,
          Paint()..color = art.ink.withValues(alpha: .34 - .065 * k),
        );
      }
    }
  }

  void drawBalls(
    List<Run> route,
    List<Run> history,
    double fraction,
    double exitDrop,
  ) {
    final run = route.first;
    for (var i = 0; i < run.balls.length; i++) {
      _ball = i;
      final ball = run.balls[i], launch = run.level.starts[i];
      final heading = Offset(
        launch.direction.x.toDouble(),
        launch.direction.y.toDouble(),
      );
      final p = route.length == 1
          ? view.center(ball.position)
          : view.center(run.ballAt(i, route[1], fraction));
      if (ball.docked) {
        final justArrived = history.isNotEmpty && !history.last.balls[i].docked;
        final drop = run.won ? exitDrop : min(1.0, fraction * 2);
        if (motion && justArrived && drop < 1) {
          sinkingBead(p, drop, () => bead(Offset.zero, false));
        }
      } else if (run.beat == 0 && fraction < .5) {
        // Show the marking on the dock at rest, then roll continuously from
        // that same spot. Keep the dock's outward rim visible as a cue.
        bead(p - heading * (.14 * (1 - fraction * 2)), false);
      } else {
        bead(p, false);
      }
    }
  }
}

class InsaneInkPaint extends SundayInkPaint with InsaneSurfaces {
  InsaneInkPaint(
    Canvas canvas,
    SceneArt art,
    this.sheet,
    bool motion,
    BoardViewport view,
    InkBlipPose pose,
  ) : super(canvas, art, null, motion, view, pose);
  @override
  final Image? sheet;
}

class InsaneZenPaint extends ZenPaint with InsaneSurfaces {
  InsaneZenPaint(
    Canvas canvas,
    SceneArt art,
    this.sheet,
    bool motion,
    BoardViewport view,
  ) : super(canvas, art, null, motion, view);
  @override
  final Image? sheet;
}
