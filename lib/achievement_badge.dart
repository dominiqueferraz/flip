import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'achievements.dart';
import 'art.dart';
import 'discoveries.dart';

/// All awards are cut from one set of original, 32-unit line drawings.
/// The edition determines the stock, ink and outline of the impression.
class AchievementBadge extends StatelessWidget {
  const AchievementBadge({
    super.key,
    required Achievement this.entry,
    required this.scene,
    this.size = 78,
    this.showCheck = false,
  });

  const AchievementBadge.sealed({
    super.key,
    required this.scene,
    this.size = 72,
  }) : entry = null,
       showCheck = false;

  final Achievement? entry;
  final SceneArt scene;
  final double size;
  final bool showCheck;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _BadgePainter(
        entry,
        scene.parade,
        showCheck && (entry?.earned ?? false),
      ),
    ),
  );
}

class _BadgePainter extends CustomPainter {
  const _BadgePainter(this.entry, this.printed, this.checked);
  final Achievement? entry;
  final bool printed, checked;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);
    final pen = _BadgeInk(canvas, printed);
    final stock = Path();
    if (printed) {
      stock.moveTo(10, 5);
      stock.lineTo(54, 5);
      stock.lineTo(60, 11);
      stock.lineTo(60, 27);
      stock.quadraticBezierTo(54, 32, 60, 37);
      stock.lineTo(60, 53);
      stock.lineTo(54, 59);
      stock.lineTo(10, 59);
      stock.lineTo(4, 53);
      stock.lineTo(4, 37);
      stock.quadraticBezierTo(10, 32, 4, 27);
      stock.lineTo(4, 11);
      stock.close();
    } else {
      stock.addOval(const Rect.fromLTWH(3, 3, 58, 58));
    }
    canvas.drawPath(stock, Paint()..color = pen.stock);
    canvas.drawPath(
      stock,
      Paint()
        ..color = pen.ink.withValues(alpha: printed ? .54 : .32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = printed ? 1.35 : 1,
    );
    final award = entry;
    final tier =
        award?.group == AchievementGroup.stars ||
        award?.group == AchievementGroup.times;
    canvas.save();
    if (tier) {
      canvas.translate(19, 7);
      canvas.scale(26 / 32);
    } else {
      canvas.translate(12, 12);
      canvas.scale(1.25);
    }
    if (award == null) {
      pen.lock(open: false);
    } else {
      switch (award.group) {
        case AchievementGroup.chapters:
          pen.chapter(award.id.substring('chapter.'.length));
        case AchievementGroup.mechanics:
        case AchievementGroup.creative:
          pen.discovery(award.id);
        case AchievementGroup.stars:
          pen.star(16, 17, 13);
        case AchievementGroup.times:
          pen.watch();
        case AchievementGroup.completion:
          pen.book(award.id);
        case AchievementGroup.paired:
          pen.pair(award.id);
      }
    }
    canvas.restore();
    if (tier && award != null) {
      final stars = award.group == AchievementGroup.stars;
      final caption = TextPainter(
        text: TextSpan(
          text: stars
              ? '${award.target}'
              : '${award.target} × ${award.seconds}s',
          style: TextStyle(
            color: pen.ink,
            fontSize: stars ? 14 : 11.5,
            fontWeight: FontWeight.w600,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      caption.paint(canvas, Offset(32 - caption.width / 2, 37));
      caption.dispose();
    }
    if (checked) {
      canvas.drawCircle(const Offset(54, 54), 8, Paint()..color = pen.stock);
      canvas.drawCircle(const Offset(54, 54), 6.8, Paint()..color = pen.ink);
      pen.line([50.8, 54, 53, 56.3, 57.4, 51.7], color: pen.stock);
    }
  }

  @override
  bool shouldRepaint(_BadgePainter old) =>
      old.entry?.id != entry?.id ||
      old.printed != printed ||
      old.checked != checked;
}

class _BadgeInk {
  _BadgeInk(this.c, this.printed);
  final Canvas c;
  final bool printed;
  Color get ink => printed ? const Color(0xff463346) : const Color(0xff2e524d);
  Color get stock =>
      printed ? const Color(0xffffefcf) : const Color(0xffeaf0e2);
  Color get tint => printed ? const Color(0xffeda084) : const Color(0xffa6c7ae);
  Paint pen(Color color) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = printed ? 1.85 : 1.65
    ..strokeCap = printed ? StrokeCap.square : StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void draw(Path path, {Color? fill, Color? color}) {
    if (fill != null) c.drawPath(path, Paint()..color = fill);
    c.drawPath(path, pen(color ?? ink));
  }

  Path points(List<double> xy, {bool closed = false}) => Path()
    ..addPolygon([
      for (var i = 0; i < xy.length; i += 2) Offset(xy[i], xy[i + 1]),
    ], closed);
  void line(List<double> xy, {Color? color}) => draw(points(xy), color: color);
  void shape(List<double> xy, {Color? fill}) =>
      draw(points(xy, closed: true), fill: fill ?? tint);
  void oval(double x, double y, double w, double h, {Color? fill}) =>
      draw(Path()..addOval(Rect.fromLTWH(x, y, w, h)), fill: fill);
  void dot(double x, double y, [double r = 2]) =>
      c.drawCircle(Offset(x, y), r, Paint()..color = ink);
  void box(double x, double y, double w, double h, {Color? fill}) => draw(
    Path()..addRRect(
      RRect.fromLTRBR(x, y, x + w, y + h, const Radius.circular(1.8)),
    ),
    fill: fill,
  );
  void star(double x, double y, double r) {
    final coords = <double>[];
    for (var i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * math.pi / 5;
      final radius = i.isEven ? r : r * .46;
      coords.addAll([
        x + radius * math.cos(angle),
        y + radius * math.sin(angle),
      ]);
    }
    shape(coords);
  }

  void watch() {
    oval(5, 7, 22, 22, fill: tint);
    line([16, 10, 16, 18, 21, 15]);
    line([13, 3, 19, 3]);
    line([16, 3, 16, 6]);
    line([25, 7, 27, 5]);
  }

  void lock({required bool open}) {
    final shackle = Path()
      ..moveTo(10, 15)
      ..lineTo(10, 10)
      ..cubicTo(10, 2, 22, 2, 22, 10)
      ..lineTo(22, open ? 9 : 15);
    if (open) {
      c.save();
      c.translate(-3, -2);
      draw(shackle);
      c.restore();
    } else {
      draw(shackle);
    }
    box(6, 15, 21, 13, fill: tint);
    dot(16.5, 21, 1.8);
  }

  void shield() {
    draw(
      Path()
        ..moveTo(5, 7)
        ..quadraticBezierTo(11, 7, 16, 3)
        ..quadraticBezierTo(21, 7, 27, 7)
        ..lineTo(26, 16)
        ..quadraticBezierTo(25, 23, 16, 29)
        ..quadraticBezierTo(7, 24, 6, 16)
        ..close(),
      fill: tint,
    );
  }

  void mirror() {
    shape([4, 24, 24, 4, 28, 8, 8, 28]);
    dot(16, 16, 1.7);
  }

  void crate(double x, double y, double s) {
    box(x, y, s, s, fill: tint);
    line([x + 3, y + s - 3, x + s - 3, y + 3]);
  }

  void bounce() {
    box(25, 4, 4, 24, fill: tint);
    line([4, 6, 21, 16, 5, 26]);
    line([6, 20, 5, 26, 12, 26]);
  }

  void arch(double x, double y, double w, double h) {
    draw(
      Path()
        ..moveTo(x, y + h)
        ..lineTo(x, y + w / 2)
        ..cubicTo(x, y - 2, x + w, y - 2, x + w, y + w / 2)
        ..lineTo(x + w, y + h)
        ..close(),
      fill: tint,
    );
  }

  void discovery(String id) {
    switch (Discovery.values.byName(id)) {
      case Discovery.latch:
        lock(open: true);
      case Discovery.block:
        bounce();
      case Discovery.backboard:
        bounce();
        dot(27, 10, 1.1);
      case Discovery.wrap:
        line([4, 5, 4, 10]);
        line([4, 22, 4, 27]);
        line([28, 5, 28, 10]);
        line([28, 22, 28, 27]);
        line([2, 16, 12, 16, 8, 12]);
        line([12, 16, 8, 20]);
        line([19, 16, 29, 16, 25, 12]);
        line([29, 16, 25, 20]);
      case Discovery.floor:
        shape([3, 18, 16, 15, 29, 18, 17, 26]);
        line([17, 16, 13, 20, 18, 20, 16, 24]);
        line([7, 5, 12, 12, 20, 5]);
        dot(22, 4);
      case Discovery.climb:
        line([7, 27, 7, 6]);
        line([25, 27, 25, 6]);
        line([16, 25, 16, 7, 11, 12]);
        line([16, 7, 21, 12]);
      case Discovery.twoWays:
        line([5, 25, 5, 17, 23, 17, 23, 6]);
        line([5, 17, 5, 6, 18, 6]);
        dot(5, 25, 2.5);
        shape([20, 7, 23, 3, 26, 7]);
      case Discovery.shortcut:
        arch(10, 12, 13, 13);
        line([3, 24, 29, 24]);
        line([4, 21, 4, 7, 28, 7, 28, 20]);
      case Discovery.doorstop:
        crate(2, 11, 12);
        crate(17, 11, 12);
      case Discovery.twoTone:
        for (var i = 0; i < 8; i++) {
          final angle = i * math.pi / 4;
          final x = 16 + 10 * math.cos(angle), y = 16 + 10 * math.sin(angle);
          oval(x - 2.7, y - 2.7, 5.4, 5.4, fill: i.isEven ? tint : stock);
        }
      case Discovery.rainCheck:
        shield();
        draw(
          Path()
            ..moveTo(12, 13)
            ..cubicTo(22, 7, 24, 22, 14, 21),
        );
        line([14, 17, 11, 21, 15, 24]);
      case Discovery.roundTrip:
        line([9, 26, 9, 6, 4, 11]);
        line([9, 6, 14, 11]);
        line([23, 6, 23, 26, 18, 21]);
        line([23, 26, 28, 21]);
      case Discovery.quiet:
        box(6, 8, 20, 16, fill: tint);
        line([2, 16, 28, 16, 23, 12]);
        line([28, 16, 23, 20]);
      case Discovery.comeBack:
        shape([10, 3, 17, 3, 15, 11, 10, 11]);
        shape([10, 22, 17, 22, 16, 29, 10, 29]);
        line([4, 16, 28, 16, 23, 12]);
        line([28, 16, 23, 20]);
      case Discovery.handoff:
        mirror();
        oval(3, 3, 7, 7, fill: tint);
        oval(22, 22, 7, 7, fill: stock);
    }
  }

  void chapter(String chapter) {
    switch (chapter) {
      case 'flip':
        mirror();
      case 'glass':
        shape([4, 7, 17, 4, 14, 14, 19, 17, 5, 26]);
        shape([21, 6, 28, 9, 25, 25, 17, 18]);
      case 'color':
        oval(5, 13, 13, 13, fill: stock);
        oval(14, 13, 13, 13, fill: tint);
        oval(10, 4, 13, 13, fill: stock);
      case 'traffic':
        box(3, 10, 26, 10, fill: tint);
        line([9, 11, 5, 19]);
        line([18, 11, 13, 19]);
        line([26, 11, 21, 19]);
        line([8, 21, 8, 27]);
        line([24, 21, 24, 27]);
      case 'swivel':
        mirror();
        draw(
          Path()
            ..moveTo(5, 17)
            ..cubicTo(3, 10, 8, 5, 14, 4),
        );
        line([10, 3, 15, 4, 12, 8]);
      case 'trail':
        draw(
          Path()
            ..moveTo(5, 26)
            ..cubicTo(26, 26, 4, 7, 25, 7),
        );
        dot(5, 26);
        oval(22, 4, 6, 6, fill: tint);
      case 'masonry':
        if (printed) {
          line([4, 27, 4, 5, 23, 5, 23, 13]);
          line([5, 14, 15, 5]);
          box(16, 15, 13, 10, fill: tint);
        } else {
          oval(5, 10, 22, 17, fill: tint);
          shape([
            10,
            10,
            15,
            11,
            17,
            7,
            18,
            11,
            23,
            10,
            18,
            15,
            15,
            12,
          ], fill: stock);
          line([17, 10, 18, 5]);
        }
      case 'fault_lines':
        if (printed) {
          line([4, 6, 4, 26, 28, 26]);
          box(9, 6, 16, 4, fill: tint);
          shape([12, 11, 21, 11, 16, 17]);
          line([9, 21, 14, 21, 17, 18, 21, 21, 26, 21]);
        } else {
          draw(
            Path()
              ..moveTo(14, 28)
              ..cubicTo(14, 19, 22, 14, 20, 4),
          );
          draw(
            Path()
              ..moveTo(17, 20)
              ..cubicTo(5, 21, 7, 15, 5, 13)
              ..quadraticBezierTo(16, 12, 17, 20)
              ..close(),
            fill: tint,
          );
          draw(
            Path()
              ..moveTo(20, 13)
              ..quadraticBezierTo(20, 5, 28, 6)
              ..quadraticBezierTo(27, 13, 20, 13)
              ..close(),
            fill: tint,
          );
        }
      case 'switchboard':
        if (printed) {
          box(3, 6, 26, 19, fill: stock);
          oval(7, 11, 5, 5, fill: tint);
          oval(20, 11, 5, 5, fill: tint);
          draw(
            Path()
              ..moveTo(9.5, 14)
              ..cubicTo(9, 30, 23, 30, 22.5, 14),
          );
        } else {
          line([13, 28, 17, 5]);
          line([11, 19, 17, 20]);
          line([14, 11, 19, 12]);
          shape([16, 15, 20, 9, 26, 9, 22, 14]);
          shape([13, 22, 7, 19, 5, 14, 11, 17]);
          line([5, 3, 4, 6]);
        }
      case 'freight':
        if (printed) {
          line([6, 27, 6, 12, 17, 4, 28, 12, 10, 12]);
          line([8, 22, 16, 12]);
          line([23, 13, 23, 19]);
          crate(19, 20, 8);
        } else {
          draw(
            Path()
              ..moveTo(15, 22)
              ..cubicTo(5, 17, 3, 5, 7, 5)
              ..cubicTo(13, 5, 16, 15, 15, 22)
              ..close(),
            fill: tint,
          );
          draw(
            Path()
              ..moveTo(16, 22)
              ..cubicTo(17, 18, 22, 9, 28, 10)
              ..cubicTo(29, 15, 25, 21, 16, 22)
              ..close(),
            fill: tint,
          );
          oval(12, 21, 7, 6, fill: stock);
        }
      case 'furnace':
        if (printed) {
          arch(4, 5, 24, 22);
          arch(10, 13, 12, 14);
          shape([14, 23, 17, 16, 19, 23], fill: stock);
        } else {
          draw(
            Path()
              ..moveTo(16, 19)
              ..cubicTo(9, 22, 3, 15, 5, 9)
              ..quadraticBezierTo(9, 8, 13, 13)
              ..cubicTo(9, 4, 21, 2, 21, 11)
              ..quadraticBezierTo(29, 7, 27, 14)
              ..quadraticBezierTo(23, 21, 16, 19)
              ..close(),
            fill: tint,
          );
          dot(16, 16);
          draw(
            Path()
              ..moveTo(16, 19)
              ..quadraticBezierTo(15, 23, 19, 29),
          );
        }
      case 'clockwork':
        if (printed) {
          shape([4, 14, 20, 6, 24, 12, 7, 20]);
          line([20, 6, 23, 5, 26, 11, 24, 12]);
          line([16, 16, 16, 22, 10, 28]);
          line([16, 22, 22, 28]);
        } else {
          oval(13, 7, 6, 17, fill: tint);
          oval(12, 5, 8, 6, fill: stock);
          shape([13, 11, 7, 13, 4, 26, 11, 22]);
          shape([19, 11, 25, 13, 28, 26, 21, 22]);
        }
      case 'needles':
        if (printed) {
          line([3, 23, 29, 23]);
          draw(
            Path()
              ..moveTo(4, 24)
              ..quadraticBezierTo(16, 8, 28, 24),
          );
          line([9, 19, 9, 22]);
          line([23, 19, 23, 22]);
          line([8, 10, 16, 6]);
          oval(17, 4, 6, 6, fill: tint);
        } else {
          line([5, 25, 22, 6]);
          oval(20, 4, 6, 7, fill: tint);
          dot(23, 7, 1);
          draw(
            Path()
              ..moveTo(4, 27)
              ..quadraticBezierTo(9, 22, 16, 25),
          );
          line([20, 25, 24, 22]);
          line([26, 24, 29, 22]);
        }
      case 'pulse':
        if (printed) {
          draw(
            Path()
              ..moveTo(4, 13)
              ..lineTo(23, 24)
              ..quadraticBezierTo(8, 30, 4, 13)
              ..close(),
            fill: tint,
          );
          line([14, 18, 21, 8]);
          dot(22, 7);
          line([12, 25, 10, 29, 20, 29]);
        } else {
          shape([3, 8, 12, 12, 14, 22, 6, 18]);
          shape([17, 19, 21, 8, 29, 4, 26, 16]);
          line([8, 27, 16, 23, 23, 23]);
        }
      case 'passage':
        if (printed) {
          box(8, 12, 16, 9, fill: tint);
          box(2, 14, 6, 5, fill: stock);
          box(24, 14, 6, 5, fill: stock);
          line([13, 12, 13, 6, 19, 6, 19, 12]);
          line([15, 21, 15, 26, 20, 26]);
        } else {
          shape([3, 25, 14, 7, 24, 25]);
          shape([15, 25, 23, 12, 30, 25], fill: stock);
          line([11, 13, 14, 15, 16, 12]);
        }
      case 'gravity':
        if (printed) {
          c.save();
          c.translate(16, 16);
          c.rotate(-.55);
          oval(-14, -5, 28, 10);
          c.restore();
          oval(9, 9, 14, 14, fill: tint);
          dot(26, 8, 2);
        } else {
          oval(4, 20, 24, 6);
          draw(
            Path()
              ..moveTo(9, 21)
              ..quadraticBezierTo(8, 13, 16, 12)
              ..quadraticBezierTo(22, 12, 24, 20)
              ..quadraticBezierTo(18, 23, 9, 21)
              ..close(),
            fill: tint,
          );
          line([4, 8, 12, 8]);
          line([4, 12, 9, 12]);
        }
      case 'shield':
        if (printed) {
          shape([
            3,
            14,
            16,
            5,
            29,
            14,
            27,
            14,
            27,
            27,
            5,
            27,
            5,
            14,
          ], fill: stock);
          box(9, 14, 14, 13, fill: tint);
          line([13, 20, 19, 20]);
          line([16, 17, 16, 23]);
        } else {
          draw(
            Path()
              ..moveTo(3, 21)
              ..cubicTo(10, 12, 20, 24, 29, 14),
          );
          draw(
            Path()
              ..moveTo(4, 26)
              ..cubicTo(12, 17, 21, 28, 28, 21),
          );
          oval(8, 6, 10, 10, fill: tint);
        }
      case 'stamp':
        if (printed) {
          shape([11, 4, 21, 4, 20, 12, 24, 21, 8, 21, 12, 12]);
          line([6, 24, 26, 24]);
          line([12, 26, 11, 29]);
          line([20, 26, 21, 29]);
        } else {
          draw(
            Path()
              ..moveTo(6, 4)
              ..cubicTo(28, 12, 3, 17, 23, 28),
          );
          draw(
            Path()
              ..moveTo(14, 4)
              ..cubicTo(32, 13, 12, 18, 29, 26),
          );
          line([3, 22, 7, 21]);
          line([5, 26, 10, 25]);
        }
      case 'timed-stones':
        if (printed) {
          line([7, 28, 7, 5]);
          shape([7, 5, 26, 5, 22, 11, 26, 16, 7, 16]);
          line([14, 6, 14, 15]);
        } else {
          oval(3, 17, 26, 10, fill: tint);
          shape([10, 21, 19, 5, 19, 21], fill: stock);
          line([19, 21, 24, 23]);
        }
      case 'timed-terrace':
        if (printed) {
          box(3, 7, 26, 18, fill: tint);
          line([16, 8, 16, 24]);
          line([5, 16, 27, 16]);
        } else {
          arch(8, 5, 16, 22);
          line([10, 19, 22, 19]);
          dot(16, 12);
        }
      case 'timed-pond':
        if (printed) {
          line([3, 18, 9, 16, 17, 18, 29, 14]);
          line([3, 24, 11, 22, 19, 24, 29, 20]);
          oval(9, 5, 10, 10, fill: tint);
          draw(
            Path()
              ..moveTo(17, 9)
              ..quadraticBezierTo(11, 6, 12, 11)
              ..quadraticBezierTo(13, 13, 15, 11),
          );
          return;
        }
        line([6, 4, 26, 4]);
        line([6, 28, 26, 28]);
        shape([8, 6, 24, 6, 17, 16, 24, 26, 8, 26, 15, 16]);
        line([12, 23, 20, 23]);
      case 'timed-channels':
        if (printed) {
          box(3, 10, 26, 16, fill: tint);
          shape([8, 10, 11, 6, 18, 6, 21, 10]);
          oval(12, 13, 10, 10, fill: stock);
        } else {
          box(11, 14, 10, 14, fill: tint);
          shape([13, 11, 16, 3, 19, 9, 17, 12]);
          line([12, 21, 16, 21]);
        }
      case 'timed-crossing':
        if (printed) {
          oval(4, 5, 24, 23, fill: tint);
          oval(10, 5, 12, 23);
          line([5, 16, 27, 16]);
        } else {
          line([5, 26, 27, 26]);
          line([10, 23, 20, 9]);
          draw(
            Path()
              ..moveTo(20, 7)
              ..cubicTo(25, 7, 16, 5, 22, 2),
          );
        }
      case 'timed-daybreak':
        if (printed) {
          box(4, 6, 24, 21, fill: stock);
          box(7, 10, 7, 8, fill: tint);
          line([17, 11, 25, 11]);
          line([17, 16, 25, 16]);
          line([8, 22, 24, 22]);
        } else {
          box(10, 4, 12, 24, fill: tint);
          oval(12, 7, 8, 8, fill: stock);
          line([16, 9, 16, 12, 18, 12]);
          line([14, 24, 18, 24]);
        }
      case 'insane-1':
        if (printed) {
          draw(
            Path()
              ..moveTo(4, 6)
              ..lineTo(4, 17)
              ..cubicTo(4, 32, 27, 32, 27, 17)
              ..lineTo(27, 6)
              ..lineTo(21, 6)
              ..lineTo(21, 17)
              ..cubicTo(21, 24, 10, 24, 10, 17)
              ..lineTo(10, 6)
              ..close(),
            fill: tint,
          );
          line([5, 12, 9, 12]);
          line([22, 12, 26, 12]);
          dot(15, 10);
          return;
        }
        draw(
          Path()
            ..moveTo(3, 22)
            ..cubicTo(12, 24, 12, 4, 27, 6),
        );
        draw(
          Path()
            ..moveTo(4, 27)
            ..cubicTo(18, 26, 16, 9, 29, 10),
        );
        dot(7, 10);
      case 'insane-2':
        if (printed) {
          oval(2, 8, 28, 16, fill: tint);
          oval(7, 12, 18, 8, fill: stock);
          dot(23, 11);
          line([15, 6, 21, 6]);
          return;
        }
        oval(5, 5, 22, 22, fill: tint);
        oval(11, 6, 17, 17, fill: stock);
        dot(5, 7, 1.3);
      case 'insane-3':
        if (printed) {
          line([3, 16, 12, 16]);
          line([21, 16, 29, 16]);
          star(16, 16, 8);
          line([7, 5, 10, 8]);
          line([22, 24, 25, 27]);
          return;
        }
        line([3, 25, 14, 16]);
        line([5, 17, 12, 12]);
        line([11, 27, 20, 21]);
        star(21, 11, 8);
      case 'insane-4':
        if (printed) {
          box(6, 7, 20, 18, fill: tint);
          oval(6, 4, 20, 6, fill: stock);
          draw(
            Path()
              ..moveTo(7, 15)
              ..quadraticBezierTo(16, 19, 25, 15),
          );
          dot(12, 20, 1);
          dot(20, 20, 1);
          return;
        }
        oval(6, 10, 20, 13, fill: tint);
        line([13, 17, 22, 4]);
        line([17, 17, 10, 28]);
        dot(16, 16);
      case 'insane-5':
        if (printed) {
          line([17, 2, 17, 10, 7, 19, 4, 27]);
          line([7, 19, 11, 27]);
          line([17, 10, 19, 18, 15, 27]);
          line([19, 18, 27, 26]);
          dot(17, 10);
          return;
        }
        draw(
          Path()
            ..moveTo(4, 19)
            ..cubicTo(4, 5, 29, 4, 27, 16)
            ..cubicTo(26, 28, 7, 29, 8, 19)
            ..cubicTo(9, 11, 22, 10, 22, 16)
            ..quadraticBezierTo(21, 22, 15, 20),
        );
        dot(16, 16);
      case 'insane-6':
        if (printed) {
          shape([4, 11, 11, 4, 21, 4, 28, 11, 28, 21, 21, 28, 11, 28, 4, 21]);
          oval(9, 9, 14, 14, fill: stock);
          dot(16, 16);
          return;
        }
        oval(7, 7, 18, 18, fill: tint);
        c.save();
        c.translate(16, 16);
        c.rotate(-.42);
        oval(-14, -4, 28, 8);
        c.restore();
        dot(16, 16);
      default:
        book('first.0');
    }
  }

  void book(String id) {
    final parts = id.split('.');
    final family = parts.first;
    final page =
        family == 'first' || family == 'half' || family == 'perfectFirst';
    if (page) {
      shape([7, 3, 20, 3, 26, 9, 26, 28, 7, 28], fill: stock);
      shape([20, 3, 26, 9, 20, 9]);
    } else {
      if (family == 'all') {
        line([3, 8, 3, 29, 24, 29]);
      }
      box(6, 4, 21, 22, fill: tint);
      line([11, 5, 11, 25]);
    }
    if (family.startsWith('perfect')) {
      star(18, 16, 5);
    } else if (family == 'half') {
      oval(12, 11, 10, 10, fill: tint);
      line([17, 12, 17, 20]);
    } else {
      line([13, 16, 16, 19, 22, 12]);
    }
    final bookNumber = parts.length > 1 ? int.parse(parts[1]) + 1 : 0;
    for (var i = 0; i < bookNumber; i++) {
      dot(14 + i * 3.3, 23, 1);
    }
  }

  void pair(String id) {
    box(13, 4, 16, 19, fill: tint);
    oval(2, 9, 21, 20, fill: stock);
    switch (id) {
      case 'perfectPair':
        star(12.5, 19, 6);
      case 'side':
        line([9, 24, 9, 14, 17, 14, 15, 18, 9, 18]);
      case 'three':
        for (var i = 0; i < 3; i++) {
          line([8 + i * 4.0, 22, 8 + i * 4.0, 15]);
        }
      case 'feature':
        box(8, 13, 10, 12, fill: tint);
        line([11, 14, 11, 24]);
      case 'editions':
        line([6, 19, 9, 22, 15, 15]);
        line([12, 21, 14, 23, 19, 17]);
      default:
        box(8, 14, 10, 10, fill: tint);
        line([8, 19, 18, 19]);
        line([13, 14, 13, 24]);
    }
  }
}
