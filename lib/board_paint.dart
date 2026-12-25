import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'board_viewport.dart';
import 'rules.dart';

/// Subscribe through Flutter's image cache so rebuilding on a beat never
/// decodes a sprite, and leaving the board releases this view's image handle.
class BoardTexture extends StatefulWidget {
  const BoardTexture({super.key, required this.asset, required this.builder});
  final String asset;
  final Widget Function(ui.Image?) builder;
  @override
  State<BoardTexture> createState() => _BoardTextureState();
}

class _BoardTextureState extends State<BoardTexture> {
  ImageStream? stream;
  ImageInfo? info;
  late final listener = ImageStreamListener((image, synchronous) {
    final previous = info;
    if (synchronous) {
      info = image;
    } else {
      setState(() => info = image);
    }
    previous?.dispose();
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = AssetImage(widget.asset)
        .resolve(createLocalImageConfiguration(context));
    if (next.key == stream?.key) return;
    stream?.removeListener(listener);
    stream = next..addListener(listener);
  }

  @override
  void dispose() {
    stream?.removeListener(listener);
    info?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(info?.image);
}

abstract class BoardPaint {
  BoardViewport get view;
  bool get motion;
  Canvas get canvas;
  void edge(Rect bounds, bool wraps);
  void mirror(
    Offset p,
    bool backslash,
    bool spring,
    double flipAge,
    double? hitAge,
    double reach,
    double clearance,
  );
  void glass(Offset p, double impact);
  void fracture(Offset p, double age);
  void tintRing(Offset p, bool violet);
  void bar(Offset p, bool violet, bool passes);
  void wall(Offset p);
  void gate(Offset p, bool open);
  void sweeper(Offset start, Offset end, Offset p);
  void tunnel(Offset p);
  void latch(Offset p, int count, int charges);
  void bit(Offset p, {bool? violet});

  void numberedPickup(
    Offset p,
    int group, {
    required bool active,
    bool? violet,
  });

  // Centered, equal-height figures keep the group legible even on small cells.
  void pickupDigit(int group, Color color, double weight) {
    final path = Path();
    switch (group) {
      case 1:
        path
          ..moveTo(-.075, -.066)
          ..lineTo(.012, -.126)
          ..lineTo(.012, .124)
          ..moveTo(-.072, .124)
          ..lineTo(.09, .124);
      case 2:
        path
          ..moveTo(-.09, -.069)
          ..cubicTo(-.066, -.165, .094, -.145, .09, -.046)
          ..cubicTo(.09, .012, -.011, .046, -.092, .124)
          ..lineTo(.097, .124);
      case 3:
        path
          ..moveTo(-.087, -.088)
          ..cubicTo(-.022, -.166, .137, -.113, .065, -.032)
          ..quadraticBezierTo(.046, -.01, -.014, -.006)
          ..cubicTo(.159, -.011, .094, .209, -.095, .095);
      default:
        throw ArgumentError.value(group, 'group');
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = weight
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  // Draw in dock coordinates: +x is the authored direction of launch.
  static const sourceMouth = Rect.fromLTRB(-.125, -.29, .125, .29);
  void source(Offset p, Offset heading) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(heading.direction);
    final hood = Path()
      ..moveTo(0, -.335)
      ..lineTo(-.19, -.30)
      ..cubicTo(-.40, -.26, -.40, .26, -.19, .30)
      ..lineTo(0, .335)
      ..close();
    sourceSurface(hood, sourceMouth);
    canvas.restore();
  }

  void sourceSurface(Path hood, Rect mouth);

  void emergingBead(
    Offset start,
    Offset heading,
    Offset position,
    bool violet,
    double progress,
  ) {
    canvas.save();
    canvas.translate(start.dx, start.dy);
    canvas.rotate(heading.direction);
    // Inside the dock, only the aperture reveals the ball. Beyond its lip
    // the ball's full silhouette can travel along the first beat.
    final travel = position - start;
    final forward = travel.dx * heading.dx + travel.dy * heading.dy;
    final visible = Path()
      ..addOval(sourceMouth)
      ..addRect(Rect.fromLTRB(0, -.5, forward + .5, .5));
    canvas.clipPath(visible);
    canvas.rotate(-heading.direction);
    final remaining = 1 - progress;
    final emerging = travel - heading * (.37 * remaining * remaining);
    canvas.translate(emerging.dx, emerging.dy);
    canvas.scale(1 - .48 * remaining * remaining);
    bead(Offset.zero, violet);
    canvas.restore();
  }

  // Both materials and the ball's foreground clipping use this near edge.
  Rect wellMouth(Offset p) =>
      Rect.fromCenter(center: p, width: .78, height: .31);

  /// The front lip hides the ball as it settles into an open well.
  void sinkingBead(Offset center, double t, VoidCallback drawBead) {
    final mouth = wellMouth(center);
    final clip = Path()
      ..addOval(mouth)
      ..addRect(
        Rect.fromLTRB(
          mouth.left,
          mouth.top - .35,
          mouth.right,
          mouth.center.dy,
        ),
      );
    canvas.save();
    canvas.clipPath(clip);
    canvas.translate(center.dx, center.dy + .46 * t * t);
    canvas.scale(1 - .65 * t);
    drawBead();
    canvas.restore();
  }

  void exit(Offset p, bool open);
  void bead(Offset p, bool violet);
  void forecast(List<Run> route, double fraction) {
    for (var i = 0; i + 1 < route.length; i++) {
      final from = route[i], to = route[i + 1];
      if (to.collision != null) break;
      // lightAt reverses halfway through a bounce. Reveal the return path
      // only once the bead itself has reached that turnaround.
      final approachingBounce = to.bounced && (i > 0 || fraction < .5);
      forecastBeat(from, to, i, fraction, approachingBounce ? .5 : 1);
      if (approachingBounce) break;
    }
  }

  void forecastBeat(Run from, Run to, int index, double fraction, double end);
  void wake(List<Run> history, List<Run> route, double fraction);
  void ribbonSegment(Offset a, Offset b);

  void ribbon(Offset p, Offset q, Rect bounds, bool wraps) {
    final delta = q - p;
    if (delta.dx.abs() > .001 && delta.dy.abs() > .001) return;
    if (delta.dx.abs() <= 1.001 && delta.dy.abs() <= view.rowPitch + .001) {
      ribbonSegment(p, q);
    } else if (wraps && delta.dx.abs() >= bounds.width - 1.001) {
      final shift = Offset(delta.dx.sign * bounds.width, 0);
      ribbonSegment(p, q - shift);
      ribbonSegment(p + shift, q);
    } else if (wraps &&
        delta.dy.abs() >= bounds.height - view.rowPitch - .001) {
      final shift = Offset(0, delta.dy.sign * bounds.height);
      ribbonSegment(p, q - shift);
      ribbonSegment(p + shift, q);
    }
  }

  /// Yield only continuous motion, including the two legs of a bounce.
  /// A tunnel and a wrap each have a discontinuity in Run.lightAt.
  Iterable<(Offset, Offset, double, double)> spans(
    Run from,
    Run to,
    double start,
    double end,
  ) sync* {
    final cuts = [
      start,
      if (start < .5 && end > .5 && (to.bounced || from.level.wraps)) .5,
      if (start < .85 && end > .85 && from.transfersTo(to)) .85,
      end,
    ];
    for (var i = 1; i < cuts.length; i++) {
      final a = cuts[i - 1], b = cuts[i];
      if (b - a < .0001) continue;
      final first = from.lightAt(to, a + .00001),
          last = from.lightAt(to, b - .00001);
      final p = view.center(first), q = view.center(last);
      if ((q - p).distance > .001) yield (p, q, a, b);
    }
  }
}
