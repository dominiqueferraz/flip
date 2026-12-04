import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'art.dart';
import 'board_paint.dart';
import 'board_viewport.dart';
import 'rules.dart';

// Reading order of the botanical source sheet, packed six per atlas row.
enum BotanicalPiece {
  persimmon,
  sideSplit,
  verticalSplit,
  kelpCurl,
  kelp,
  looseningKelp,
  bamboo,
  openBamboo,
  rainPool,
  samaras,
  leafPrint,
  bud,
  openingBud,
  flower,
  ginkgo,
  seatedSamaras,
}

/// All coordinates are in board cells. The masks and paper scan in the atlas
/// come from the same chapter studies as the background plates.
class ZenPaint extends BoardPaint {
  ZenPaint(this.canvas, this.art, this.texture, this.motion, this.view);
  @override
  final BoardViewport view;
  @override
  final Canvas canvas;
  final SceneArt art;
  final ui.Image? texture;
  @override
  final bool motion;
  static const cream = Color(0xffffedcd);
  static const tint = Color(0xff513992);
  static const indigo = Color(0xff3a436a);
  static const teal = Color(0xff365b5f);
  static const clay = Color(0xff5b3325);
  static const brass = Color(0xffffbc56);
  late final column = art.setting != null
      ? 0
      : [
          'flip',
          'glass',
          'color',
          'traffic',
          'swivel',
          'trail',
        ].indexOf(art.chapter);
  Color get pigment =>
      art.setting?.pigment ??
      switch (art.chapter) {
        'flip' => indigo,
        'glass' => teal,
        'color' => tint,
        'traffic' => clay,
        'swivel' => const Color(0xfff7e6c9),
        'trail' => const Color(0xfff8ead2),
        _ => cream,
      };

  void _line(Offset a, Offset b, Color color, double width) => canvas.drawLine(
    a,
    b,
    Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width,
  );
  void _ring(Offset p, double radius, Color color, double width) =>
      canvas.drawCircle(
        p,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = color,
      );
  void _stamp(int col, int row, Rect dest, {Color? tint, double opacity = 1}) {
    final image = texture;
    if (image == null) return;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(col * 128.0 + 2, row * 128.0 + 2, 124, 124),
      dest,
      Paint()
        ..color = const Color(0xffffffff).withValues(alpha: opacity)
        ..filterQuality = FilterQuality.medium
        ..colorFilter = tint == null
            ? null
            : ColorFilter.mode(tint, BlendMode.srcATop),
    );
  }

  void specimen(BotanicalPiece piece, Rect bounds, {double opacity = 1}) {
    if (texture == null) {
      canvas.drawOval(
        bounds,
        Paint()..color = pigment.withValues(alpha: opacity),
      );
      return;
    }
    _stamp(piece.index % 6, 4 + piece.index ~/ 6, bounds, opacity: opacity);
  }

  void _shadow(Path path, Offset from, Offset to, Color color, double opacity) {
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(from, to, [
          color.withValues(alpha: opacity),
          color.withValues(alpha: 0),
        ]),
    );
  }

  @override
  void edge(Rect bounds, bool wraps) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .022
      ..color = pigment.withValues(alpha: wraps ? .65 : .36);
    final len = wraps ? .34 : .18;
    for (final (p, dx, dy) in [
      (bounds.topLeft, 1, 1),
      (bounds.topRight, -1, 1),
      (bounds.bottomLeft, 1, -1),
      (bounds.bottomRight, -1, -1),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(p.dx + dx * len, p.dy)
          ..lineTo(p.dx, p.dy)
          ..lineTo(p.dx, p.dy + dy * len),
        paint,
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
    final metal = spring ? brass : pigment;
    canvas.save();
    canvas.translate(p.dx, p.dy);
    if (!backslash) canvas.scale(-1, 1);
    final age = spring ? hitAge : flipAge;
    if (motion && age != null && age >= 0 && age < .5) {
      final remaining = 1 - age * 2;
      canvas.rotate(-pi / 2 * remaining * remaining);
    }
    final a = Offset(-reach, -reach), b = Offset(reach, reach);
    if (art.chapter == 'flip') {
      final pulse = motion && flipAge < 1 ? sin(pi * flipAge) * .12 : 0.0;
      final diameter = min(3.3 * reach + pulse, 2 * clearance);
      _stamp(
        0,
        2,
        Rect.fromCenter(center: Offset.zero, width: diameter, height: diameter),
      );
    }
    if (!spring && art.chapter != 'flip' && motion && flipAge < 1) {
      final light = pigment.withValues(alpha: (1 - flipAge) * .68);
      canvas.drawArc(
        Rect.fromCircle(
          center: Offset.zero,
          radius: min(clearance - .018, .43 + .11 * flipAge),
        ),
        -.94,
        .53,
        false,
        Paint()
          ..color = light
          ..style = PaintingStyle.stroke
          ..strokeWidth = .035,
      );
    }
    if (spring && motion && hitAge != null && hitAge < 1) {
      final pulse = 1 - hitAge;
      final radius = min(clearance, .77 + .19 * pulse);
      for (var i = 0; i < 4; i++) {
        final angle = 1.15 + i * .19;
        canvas.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: radius - i * .027),
          angle,
          .185,
          true,
          Paint()
            ..shader = ui.Gradient.radial(Offset.zero, radius, [
              brass.withValues(alpha: .12 * pulse),
              brass.withValues(alpha: (.48 - i * .07) * pulse),
            ]),
        );
      }
      for (final angle in [-1.86, -2.35, -2.88]) {
        final d = Offset(cos(angle), sin(angle));
        _line(
          d * .18,
          d * min(clearance - .01, .25 + .20 * pulse),
          brass.withValues(alpha: pulse * .8),
          .018,
        );
      }
    }
    final cast = art.chapter == 'traffic'
        ? const Offset(.30, .34)
        : const Offset(.085, .105);
    final shadow = Offset(backslash ? cast.dx : -cast.dx, cast.dy);
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(b.dx + shadow.dx, b.dy + shadow.dy + .08)
      ..lineTo(a.dx + shadow.dx, a.dy + shadow.dy + .08)
      ..close();
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: clearance)),
    );
    _shadow(
      path,
      Offset.zero,
      shadow,
      art.dark ? const Color(0xff100f1d) : pigment,
      .38,
    );
    canvas.restore();
    _line(a, b, spring ? const Color(0xff925216) : metal, .087);
    final bladeColumn = spring ? 4 : (column == 4 ? 5 : column);
    if (art.setting == null) {
      _stamp(
        bladeColumn,
        1,
        Rect.fromPoints(
          a - const Offset(.015, .015),
          b + const Offset(.015, .015),
        ),
      );
    }
    final hub = spring ? const Color(0xff56351f) : art.paper;
    canvas.drawCircle(Offset.zero, .094, Paint()..color = hub);
    _ring(Offset.zero, .098, metal, .028);
    if (spring) {
      canvas.drawCircle(
        const Offset(-.019, -.019),
        .027,
        Paint()..color = cream,
      );
    }
    canvas.restore();
  }

  @override
  void glass(Offset p, double impact) {
    final edgeInk = art.setting?.pigment ?? teal;
    final pane = art.setting == null
        ? const Color(0xffa8c5bf)
        : Color.lerp(art.paper, edgeInk, .25)!;
    final glass = Rect.fromCenter(center: p, width: .91, height: .91);
    final shift = const Offset(.42, .49);
    final shade = Path()
      ..moveTo(glass.left, glass.bottom)
      ..lineTo(glass.right, glass.top)
      ..lineTo(glass.right + shift.dx, glass.top + shift.dy)
      ..lineTo(glass.right + shift.dx, glass.bottom + shift.dy)
      ..lineTo(glass.left + shift.dx, glass.bottom + shift.dy)
      ..close();
    _shadow(
      shade,
      p,
      p + shift * 2,
      art.setting?.dark == true ? art.paper : edgeInk,
      .34,
    );
    canvas.drawRect(glass, Paint()..color = pane);
    _stamp(
      1,
      2,
      glass,
      tint: art.setting == null ? null : pane.withValues(alpha: .75),
    );
    final inset = glass.deflate(.083);
    _line(glass.topLeft, inset.topLeft, cream, .029);
    _line(glass.bottomRight, inset.bottomRight, edgeInk, .025);
    if (impact > 0) {
      final center = p + const Offset(.13, .18);
      for (final tip in [
        const Offset(-.28, -.31),
        const Offset(.26, -.28),
        const Offset(.24, .12),
        const Offset(-.24, .28),
      ]) {
        final bend = center + Offset(tip.dx * .42 + .035, tip.dy * .5);
        _line(center, bend, edgeInk, .027);
        _line(bend, Offset.lerp(bend, p + tip, impact)!, edgeInk, .017);
      }
    }
    _line(glass.topLeft, glass.topRight, const Color(0xfffffff2), .034);
    _line(
      glass.bottomRight,
      glass.topRight,
      edgeInk.withValues(alpha: .64),
      .022,
    );
  }

  @override
  void fracture(Offset p, double age) {
    if (!motion || age >= 1) return;
    final fade = 1 - age;
    for (var i = 0; i < 5; i++) {
      final theta = i * 2 * pi / 5 + .4;
      final d = Offset(cos(theta), sin(theta));
      final at = p + d * (.16 + age * .42);
      final side = Offset(-d.dy, d.dx);
      canvas.drawPath(
        Path()
          ..moveTo(at.dx, at.dy)
          ..relativeLineTo(
            d.dx * .24 + side.dx * .066,
            d.dy * .24 + side.dy * .066,
          )
          ..relativeLineTo(-side.dx * .13, -side.dy * .13)
          ..close(),
        Paint()
          ..color = (art.setting?.pigment ?? teal).withValues(
            alpha: fade * .66,
          ),
      );
    }
  }

  @override
  void tintRing(Offset p, bool violet) {
    final ink = violet ? tint : const Color(0xff75604e);
    _ring(p, .33, ink, .045);
    _ring(
      p - const Offset(.018, .02),
      .30,
      violet ? const Color(0xffe5c4fc) : cream,
      .022,
    );
    if (violet) _diamond(p, .13, tint);
  }

  @override
  void bar(Offset p, bool violet, bool passes) {
    final ink = violet ? tint : const Color(0xff715b49);
    final height = passes ? .33 : .74;
    for (final x in [-.23, 0.0, .23]) {
      final rect = Rect.fromCenter(
        center: p + Offset(x, 0),
        width: .095,
        height: height,
      );
      canvas.drawRect(
        rect.shift(const Offset(.045, .055)),
        Paint()..color = ink.withValues(alpha: .2),
      );
      canvas.drawRect(rect, Paint()..color = ink);
      _line(
        rect.topLeft,
        rect.bottomLeft,
        violet ? const Color(0xffbf96e5) : cream,
        .022,
      );
    }
    if (violet) _diamond(p + const Offset(0, .40), .068, tint);
  }

  void _diamond(Offset p, double r, Color color) {
    canvas.drawPath(
      Path()
        ..moveTo(p.dx, p.dy - r)
        ..relativeLineTo(r, r)
        ..relativeLineTo(-r, r)
        ..relativeLineTo(-r, -r)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  void wall(Offset p) {
    final ink = pigment;
    final rect = Rect.fromCenter(center: p, width: .95, height: .95);
    final shift = art.chapter == 'traffic'
        ? const Offset(.62, .50)
        : const Offset(.16, .16);
    final edge = Path()
      ..moveTo(rect.right, rect.top)
      ..relativeLineTo(shift.dx, shift.dy)
      ..relativeLineTo(0, rect.height)
      ..relativeLineTo(-rect.width, 0)
      ..relativeLineTo(-shift.dx, -shift.dy)
      ..lineTo(rect.right, rect.bottom)
      ..close();
    _shadow(
      edge,
      p,
      p + shift * 1.7,
      art.dark ? const Color(0xff100f1d) : ink,
      .48,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [
          Color.lerp(art.paper, ink, .28)!,
          Color.lerp(art.paper, ink, .49)!,
        ]),
    );
    _line(rect.topLeft, rect.topRight, cream.withValues(alpha: .84), .034);
    _line(rect.bottomLeft, rect.bottomRight, ink.withValues(alpha: .6), .032);
  }

  @override
  void gate(Offset p, bool open) {
    final postInk = art.setting?.pigment ?? clay;
    for (var i = 0; i < 5; i++) {
      final a = -2.5 + .44 * i;
      final dot = p + Offset(.34 * cos(a), -.30 + .24 * sin(a));
      canvas.drawCircle(
        dot,
        .021,
        Paint()..color = postInk.withValues(alpha: open ? .45 : .72),
      );
    }
    for (final x in [-.27, 0.0, .27]) {
      final foot = p + Offset(x, .29);
      final h = open ? .17 : .73;
      final top = foot - Offset(0, h);
      final shadow = Offset(h * .8, h * .6);
      final shade = Path()
        ..moveTo(foot.dx - .057, foot.dy)
        ..relativeLineTo(.14, 0)
        ..relativeLineTo(shadow.dx, shadow.dy)
        ..relativeLineTo(-.13, 0)
        ..close();
      _shadow(
        shade,
        foot,
        foot + shadow,
        art.setting?.dark == true ? art.paper : postInk,
        .61,
      );
      final rect = Rect.fromLTRB(
        foot.dx - .067,
        top.dy,
        foot.dx + .067,
        foot.dy,
      );
      canvas.drawRect(rect, Paint()..color = postInk);
      _stamp(3, 2, rect, tint: art.setting?.pigment.withValues(alpha: .78));
      canvas.drawOval(
        Rect.fromCenter(center: top, width: .14, height: .063),
        Paint()..color = cream,
      );
    }
  }

  @override
  void sweeper(Offset start, Offset end, Offset p) {
    _line(start, end, clay.withValues(alpha: .52), .031);
    for (final stop in [start, end]) {
      _ring(stop, .092, clay, .026);
    }
    _diamond(p + const Offset(.18, .20), .28, clay.withValues(alpha: .27));
    _diamond(p, .31, const Color(0xff813e28));
    _line(p - const Offset(.28, 0), p - const Offset(0, .28), cream, .045);
    canvas.drawCircle(p, .068, Paint()..color = cream);
  }

  @override
  void tunnel(Offset p) {
    canvas.drawCircle(
      p,
      .33,
      Paint()
        ..shader = ui.Gradient.radial(p, .34, [
          art.paper,
          Color.lerp(art.paper, pigment, .42)!,
        ]),
    );
    _ring(p, .33, pigment, .047);
    _ring(p, .20, pigment.withValues(alpha: .76), .025);
    _line(
      p + const Offset(.15, -.27),
      p + const Offset(.20, -.36),
      pigment,
      .045,
    );
    _line(
      p + const Offset(-.15, .27),
      p + const Offset(-.20, .36),
      pigment,
      .045,
    );
  }

  @override
  void latch(Offset p, int count, int charges) {
    for (var i = 0; i < count; i++) {
      final x = ((i + .5) / count - .5) * .71;
      final slot = Rect.fromCenter(
        center: p + Offset(x, 0),
        width: .52 / count,
        height: .5,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(slot, const Radius.circular(.05)),
        Paint()..color = pigment.withValues(alpha: .68),
      );
      if (i < charges) {
        canvas.drawRect(slot.deflate(.028), Paint()..color = art.amber);
        _line(slot.topLeft, slot.topRight, cream, .037);
      } else {
        _line(slot.bottomLeft, slot.bottomRight, cream, .026);
      }
    }
  }

  @override
  void bit(Offset p, {bool? violet}) {
    if (violet != null) {
      if (violet) {
        _diamond(p, .20, tint);
        _diamond(p, .085, const Color(0xffe5c4fc));
      } else {
        canvas.drawCircle(p, .166, Paint()..color = const Color(0xff75604e));
        canvas.drawCircle(p, .118, Paint()..color = cream);
      }
      return;
    }
    _diamond(p, .164, pigment);
    if (art.chapter == 'trail') {
      _stamp(5, 2, Rect.fromCenter(center: p, width: .34, height: .34));
    }
  }

  @override
  void sourceSurface(Path hood, Rect mouth) {
    final stone = Color.lerp(art.paper, pigment, .38)!;
    final recess = Color.lerp(art.paper, const Color(0xff111322), .91)!;
    canvas.drawPath(
      hood,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, -.33),
          const Offset(0, .33),
          [
            Color.lerp(art.paper, pigment, .18)!,
            stone,
            Color.lerp(art.paper, pigment, .55)!,
          ],
          const [0, .5, 1],
        ),
    );
    canvas.drawOval(mouth.inflate(.04), Paint()..color = stone);
    canvas.save();
    canvas.clipPath(Path()..addOval(mouth));
    canvas.drawOval(mouth, Paint()..color = Color.lerp(stone, recess, .5)!);
    canvas.drawOval(
      mouth.shift(const Offset(-.057, 0)),
      Paint()..color = recess,
    );
    canvas.restore();
    canvas.drawArc(
      mouth.inflate(.025),
      -pi * .46,
      pi * .92,
      false,
      Paint()
        ..color = Color.lerp(cream, art.paper, .3)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = .023,
    );
    for (final dy in [-.064, .064]) {
      _line(Offset(-.27, dy), const Offset(-.202, 0), pigment, .028);
    }
  }

  @override
  void exit(Offset p, bool open) {
    final mouth = wellMouth(p);
    final cut = mouth.inflate(.042);
    final stone = Color.lerp(art.paper, pigment, .36)!;
    // Expose the far cut face and let its lower edge disappear behind the lip.
    // This leaves the foreground on the same plane as the surrounding paper.
    canvas.drawOval(cut, Paint()..color = stone);
    canvas.save();
    canvas.clipPath(Path()..addOval(mouth));
    if (open) {
      final deep = Color.lerp(art.paper, const Color(0xff100e1b), .94)!;
      canvas.drawRect(
        mouth,
        Paint()
          ..shader = ui.Gradient.linear(mouth.topCenter, mouth.bottomCenter, [
            Color.lerp(stone, deep, .36)!,
            Color.lerp(stone, deep, .82)!,
          ]),
      );
      canvas.drawOval(
        mouth.shift(const Offset(0, .115)),
        Paint()..color = deep,
      );
    } else {
      canvas.drawRect(
        mouth,
        Paint()..color = Color.lerp(art.paper, pigment, .22)!,
      );
      for (final dx in [-.24, -.06, .12, .30]) {
        _line(
          p + Offset(dx - .08, .19),
          p + Offset(dx + .08, -.19),
          pigment,
          .022,
        );
      }
    }
    canvas.restore();
    canvas.drawArc(
      cut,
      .08,
      pi - .16,
      false,
      Paint()
        ..color = Color.lerp(art.paper, cream, .72)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = .024,
    );
  }

  @override
  void bead(Offset p, bool violet) {
    final isColor = art.chapter == 'color';
    final color = violet
        ? tint
        : isColor
        ? cream
        : pigment;
    canvas.drawCircle(p, .247, Paint()..color = color);
    if (art.setting != null) {
      _ring(p, .244, art.ink, .023);
      canvas.drawCircle(
        p + const Offset(-.075, -.085),
        .058,
        Paint()..color = cream,
      );
    } else if ((isColor && violet) || (!isColor && !violet)) {
      _stamp(column, 0, Rect.fromCenter(center: p, width: .54, height: .54));
    } else if (violet) {
      _diamond(p, .10, cream);
    } else {
      _ring(p, .247, const Color(0xff806d78), .026);
    }
  }

  @override
  void ribbonSegment(Offset a, Offset b) {
    _line(a, b, pigment.withValues(alpha: .16), .15);
    _line(a, b, pigment, .081);
  }

  Color _ink(Run run) => run.violet
      ? tint
      : art.chapter == 'color'
      ? cream
      : pigment;

  @override
  void forecastBeat(Run from, Run to, int index, double fraction, double end) {
    final lead = art.chapter == 'trail' ? .68 : .76;
    final dots = art.chapter == 'trail' ? 4 : 3;
    // Dots travel immediately ahead of the bead. Beyond them, a fine thread
    // shows the rest of the same simulation, including subsequent turns.
    final ink = _ink(from);
    for (var j = 0; j < dots; j++) {
      final f = fraction + lead + .5 * j - index;
      if (f < 0 || f >= end) continue;
      final sample = from.lightAt(to, f);
      canvas.drawCircle(view.center(sample), .060, Paint()..color = ink);
    }
    final start = max(0.0, fraction + lead + .5 * (dots - 1) + .22 - index);
    if (start >= end || art.chapter == 'trail') return;
    final thread = art.chapter == 'traffic' ? const Color(0xffffe1ae) : ink;
    for (final (p, q, _, _) in spans(from, to, start, end)) {
      _line(
        p,
        q,
        thread.withValues(
          alpha: art.dark || art.chapter == 'traffic' ? .83 : .56,
        ),
        .035,
      );
    }
  }

  /// Lay successive slices of the extracted brush along the actual last turn.
  @override
  void wake(List<Run> history, List<Run> route, double fraction) {
    final image = texture;
    if (image == null || !motion || art.chapter == 'trail') return;
    const length = 1.32, width = .56;
    final beats = [...history, ...route.take(2)];
    final end = history.length + (route.length > 1 ? fraction : 0.0);
    final start = end - length;
    for (var i = max(0, start.floor()); i < end.ceil(); i++) {
      final from = beats[i], to = beats[i + 1];
      final paint = Paint()..filterQuality = FilterQuality.medium;
      if (art.setting != null) {
        paint.colorFilter = ColorFilter.mode(_ink(from), BlendMode.srcIn);
      } else if (art.chapter == 'color' && !from.violet) {
        paint.colorFilter = const ColorFilter.mode(cream, BlendMode.srcIn);
      }
      for (final (p, q, a, b) in spans(
        from,
        to,
        max(0, start - i),
        min(1, end - i),
      )) {
        final u = (i + a - start) / length, v = (i + b - start) / length;
        final d = q - p;
        canvas.save();
        canvas.translate(p.dx, p.dy);
        canvas.rotate(d.direction);
        canvas.drawImageRect(
          image,
          Rect.fromLTRB(
            column * 128 + 2 + 124 * u,
            386,
            column * 128 + 2 + 124 * v,
            510,
          ),
          Rect.fromLTWH(0, -width / 2, d.distance, width),
          paint,
        );
        canvas.restore();
      }
    }
  }
}
