import 'dart:math';
import 'dart:ui';

import 'rules.dart';
import 'zen_paint.dart';

enum _Material {
  steelBlade,
  springBlade,
  glass,
  crackedGlass,
  cedar,
  brassPost,
  ivoryRing,
  violetRing,
  pearl,
  amethyst,
  collar,
  well,
  barredWell,
  chute,
  ivoryPost,
  violetPost,
}

/// The same physical pieces retain their pigments on every studio background.
class StudioZenPaint extends ZenPaint {
  StudioZenPaint(
    super.canvas,
    super.art,
    super.texture,
    super.motion,
    super.view,
  );

  static const _ink = Color(0xff324052),
      _ivory = Color(0xffeedbc0),
      _plum = Color(0xff714a82);

  @override
  Color get pigment => _ink;

  void _piece(_Material part, Offset p, double width, double height) {
    canvas.drawImageRect(
      texture!,
      Rect.fromLTWH(
        (part.index % 6) * 128.0 + 2,
        (9 + part.index ~/ 6) * 128.0 + 2,
        124,
        124,
      ),
      Rect.fromCenter(center: p, width: width, height: height),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void _thread(Offset a, Offset b, double width) {
    final delta = b - a;
    if (delta.distance == 0) return;
    final normal = Offset(-delta.dy, delta.dx) * (width / (2 * delta.distance));
    canvas.drawLine(
      a,
      b,
      Paint()
        ..shader = Gradient.linear(
          a - normal,
          a + normal,
          [_ivory, _ivory, _ink, _ink],
          [0, .42, .60, 1],
        )
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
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
    canvas.save();
    canvas.translate(p.dx, p.dy);
    if (!backslash) canvas.scale(-1, 1);
    final age = spring ? hitAge : flipAge;
    var angle = pi / 4;
    if (motion && age != null && age >= 0 && age < .5) {
      final remaining = 1 - age * 2;
      angle -= pi / 2 * remaining * remaining;
    }
    canvas.rotate(angle);
    _piece(
      spring ? _Material.springBlade : _Material.steelBlade,
      Offset.zero,
      2 * reach * sqrt2,
      spring ? .198 : .173,
    );
    canvas.restore();
  }

  @override
  void glass(Offset p, double impact) => _piece(
    impact > 0 ? _Material.crackedGlass : _Material.glass,
    p,
    .85,
    .85,
  );

  @override
  void wall(Offset p) => _piece(_Material.cedar, p, .94, .94);

  @override
  void tintRing(Offset p, bool violet) {
    _piece(violet ? _Material.violetRing : _Material.ivoryRing, p, .71, .71);
    if (violet) _piece(_Material.amethyst, p, .20, .20);
  }

  @override
  void bar(Offset p, bool violet, bool passes) {
    for (final x in [-.24, 0.0, .24]) {
      _piece(
        violet ? _Material.violetPost : _Material.ivoryPost,
        p + Offset(x, 0),
        .145,
        passes ? .29 : .71,
      );
    }
    if (violet) _piece(_Material.amethyst, p + const Offset(0, .25), .13, .13);
  }

  @override
  void gate(Offset p, bool open) {
    final h = open ? .235 : .72;
    for (final x in [-.24, 0.0, .24]) {
      _piece(_Material.brassPost, p + Offset(x, .34 - h / 2), .16, h);
    }
  }

  @override
  void sweeper(Offset start, Offset end, Offset p) {
    _thread(start, end, .055);
    for (final at in [start, end]) {
      _piece(_Material.ivoryRing, at, .135, .135);
    }
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(pi / 4);
    _piece(_Material.cedar, Offset.zero, .44, .44);
    _piece(_Material.pearl, Offset.zero, .17, .17);
    canvas.restore();
  }

  @override
  void bit(Offset p, {bool? violet}) {
    final part = switch (violet) {
      true => _Material.amethyst,
      false => _Material.ivoryRing,
      null => _Material.pearl,
    };
    _piece(part, p, .345, .345);
  }

  @override
  void tunnel(Offset p) => _piece(_Material.collar, p, .78, .65);

  @override
  void latch(Offset p, int count, int charges) {
    for (int i = 0; i < count; i++) {
      final slot = p + Offset(((i + .5) / count - .5) * .78, 0);
      _piece(_Material.cedar, slot, .69 / count, .50);
      final cavity = Rect.fromCenter(
        center: slot,
        width: .43 / count,
        height: .31,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(cavity, const Radius.circular(.033)),
        Paint()..color = _ink,
      );
      if (i < charges) {
        _piece(_Material.brassPost, slot, .38 / count, .29);
      } else {
        _thread(
          slot + Offset(-.16 / count, .098),
          slot + Offset(.16 / count, .098),
          .024,
        );
      }
    }
  }

  @override
  void sourceSurface(Path hood, Rect mouth) =>
      _piece(_Material.chute, const Offset(-.135, 0), .56, .60);

  @override
  void exit(Offset p, bool open) =>
      _piece(open ? _Material.well : _Material.barredWell, p, .86, .42);

  @override
  void ribbonSegment(Offset a, Offset b) => _thread(a, b, .096);

  @override
  void forecastBeat(Run from, Run to, int index, double fraction, double end) {
    // Follow the common forecast beat positions; the ivory inlay keeps each
    // dot and thread leg legible on lacquer as well as unpainted paper.
    const lead = .76;
    for (int j = 0; j < 3; j++) {
      final t = fraction + lead + j * .5 - index;
      if (t < 0 || t >= end) continue;
      final at = view.center(from.lightAt(to, t));
      canvas.drawCircle(at, .058, Paint()..color = from.violet ? _plum : _ink);
      canvas.drawCircle(
        at + const Offset(-.010, -.017),
        .029,
        Paint()..color = _ivory,
      );
    }
    final start = max(0.0, fraction + lead + 1 + .22 - index);
    if (start < end) {
      for (final (a, b, _, _) in spans(from, to, start, end)) {
        _thread(a, b, .045);
      }
    }
  }

  @override
  void bead(Offset p, bool violet) {
    final light = violet ? const Color(0xffcfaed2) : _ivory;
    final shade = violet ? _plum : _ink;
    canvas.drawCircle(
      p,
      .245,
      Paint()
        ..shader = Gradient.radial(
          p + const Offset(-.075, -.085),
          .31,
          [light, shade],
          [.18, 1],
        ),
    );
    if (violet) _piece(_Material.amethyst, p, .18, .18);
  }
}
