import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'sunday_ink_paint.dart' show SundayInkPaint;

final _caseRuns = RegExp(r'\p{Ll}+|[^\p{Ll}]+', unicode: true);
TextSpan smallCaps(String text, double size) => TextSpan(
  children: [
    for (final match in _caseRuns.allMatches(text))
      if (match[0] == match[0]!.toUpperCase())
        TextSpan(text: match[0])
      else
        TextSpan(
          text: match[0]!.toUpperCase(),
          semanticsLabel: match[0],
          style: TextStyle(fontSize: size * .80),
        ),
  ],
);

/// The chapter marks and level name share a strip of paper above the course.
class PlayHeader extends StatelessWidget {
  const PlayHeader({
    super.key,
    required this.art,
    required this.chapter,
    required this.number,
    required this.total,
    required this.par,
    required this.title,
    required this.goal,
    required this.titleStyle,
    this.buildStars,
  });

  final Widget Function(Widget parLabel)? buildStars;
  final SceneArt art;
  final String chapter, title, goal;
  final int number, total, par;
  final TextStyle titleStyle;

  static const _zenGoalStyle = TextStyle(
    fontSize: LevelCaption.objectiveFontSize,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );
  static const _zenPadding = EdgeInsets.symmetric(horizontal: 8, vertical: 7);

  static double zenOpeningHeight(
    BuildContext context,
    String goal,
    double width,
  ) {
    final text =
        TextPainter(
          text: TextSpan(
            text: goal,
            style: DefaultTextStyle.of(context).style.merge(_zenGoalStyle),
          ),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(
          maxWidth: (width - _zenPadding.horizontal).clamp(0, double.infinity),
        );
    final height = text.height + _zenPadding.vertical;
    text.dispose();
    return height;
  }

  @override
  Widget build(BuildContext context) {
    if (!art.parade) {
      final edge = Color.lerp(
        art.paper,
        art.dark ? const Color(0xff000000) : const Color(0xfffffaf1),
        .72,
      )!;
      final text = Text(
        goal,
        textAlign: TextAlign.center,
        style: _zenGoalStyle.copyWith(
          color: art.dark ? const Color(0xfffffdf6) : const Color(0xff10131a),
          shadows: [
            for (final dx in [-.8, .8])
              for (final dy in [-.8, .8])
                Shadow(color: edge, offset: Offset(dx, dy), blurRadius: 1),
          ],
        ),
      );
      return LayoutBuilder(
        builder: (context, space) {
          if (!space.hasBoundedHeight) {
            return Padding(padding: _zenPadding, child: text);
          }
          final goalLine = SizedBox(
            width: space.maxWidth - _zenPadding.horizontal,
            child: text,
          );
          final enlarged =
              MediaQuery.textScalerOf(context)
                  .scale(LevelCaption.objectiveFontSize) >
              LevelCaption.objectiveFontSize;
          return Center(
            child: enlarged
                ? SingleChildScrollView(primary: false, child: goalLine)
                : FittedBox(fit: BoxFit.scaleDown, child: goalLine),
          );
        },
      );
    }
    const ink = SundayInkPaint.ink;
    final markStyle = TextStyle(
      color: ink,
      fontSize: 11,
      fontFamily: art.headingFont,
      fontWeight: FontWeight.w700,
      letterSpacing: 1,
      height: 1.1,
      shadows: const [],
    );
    final parLabel = Text.rich(
      smallCaps('Par: $par', 11),
      semanticsLabel: 'Par: $par',
      style: markStyle,
    );
    final chapterMark = Semantics(
      label: '$chapter, level $number of $total',
      excludeSemantics: true,
      child: Wrap(
        spacing: 7,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(chapter.toUpperCase(), style: markStyle),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: CustomPaint(
              size: Size(total * 8.0 + 3, 9),
              painter: _ChapterMarks(ink, number, total),
            ),
          ),
        ],
      ),
    );
    final caption = LevelCaption(
      title: title,
      goal: goal,
      titleStyle: titleStyle.copyWith(
        color: ink,
        shadows: const [],
        fontStyle: FontStyle.italic,
      ),
      goalStyle: TextStyle(
        color: ink,
        fontSize: LevelCaption.objectiveFontSize,
        fontFamily: art.headingFont,
        fontWeight: FontWeight.w700,
        height: 1.14,
        shadows: const [],
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 5, 6, 6),
      child: CustomPaint(
        painter: _InkCaptionPaper(art.paper),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 7, 15, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: IgnorePointer(child: chapterMark)),
                  const SizedBox(width: 8),
                  buildStars?.call(parLabel) ?? IgnorePointer(child: parLabel),
                ],
              ),
              const SizedBox(height: 3),
              IgnorePointer(child: caption),
            ],
          ),
        ),
      ),
    );
  }
}

/// Measure in the player's text size so that a short objective can yield space
/// to a long title. On narrow pages the objective gets its own line.
class LevelCaption extends StatelessWidget {
  static const double objectiveFontSize = 13;

  const LevelCaption({
    super.key,
    required this.title,
    required this.goal,
    required this.titleStyle,
    required this.goalStyle,
  });
  final String title, goal;
  final TextStyle titleStyle, goalStyle;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scaler = MediaQuery.textScalerOf(context);
      double textWidth(String text, TextStyle style) {
        final painter = TextPainter(
          text: TextSpan(
            text: text,
            style: DefaultTextStyle.of(context).style.merge(style),
          ),
          textDirection: Directionality.of(context),
          textScaler: scaler,
        )..layout();
        final width = painter.width.ceilToDouble() + 4;
        painter.dispose();
        return width;
      }

      final width = constraints.maxWidth;
      final titleSpace = textWidth(title, titleStyle);
      final name = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(title, maxLines: 1, softWrap: false, style: titleStyle),
      );
      final objective = Text(goal, textAlign: TextAlign.end, style: goalStyle);
      if (titleSpace + 10 + textWidth(goal, goalStyle) > width) {
        // Keep the full objective on one line at the default size. Honor
        // enlarged text by letting it flow across the full caption width.
        final enlarged = scaler.scale(objectiveFontSize) > objectiveFontSize;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            name,
            const SizedBox(height: 4),
            if (enlarged)
              objective
            else
              FittedBox(
                alignment: Alignment.centerRight,
                fit: BoxFit.scaleDown,
                child: objective,
              ),
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SizedBox(width: titleSpace, child: name),
          const SizedBox(width: 10),
          Expanded(child: objective),
        ],
      );
    },
  );
}

class _ChapterMarks extends CustomPainter {
  const _ChapterMarks(this.ink, this.number, this.total);
  final Color ink;
  final int number, total;

  @override
  void paint(Canvas canvas, Size size) {
    final brush = Paint()
      ..color = ink
      ..strokeWidth = 1;
    for (int i = 1; i <= total; i++) {
      final x = (i - 1) * 8.0 + 4;
      brush.style = i <= number ? PaintingStyle.fill : PaintingStyle.stroke;
      final r = i == number ? 2.7 : 1.7;
      canvas.drawRect(
        Rect.fromCenter(center: Offset(x, 4.5), width: 2 * r, height: 2 * r),
        brush,
      );
    }
  }

  @override
  bool shouldRepaint(_ChapterMarks old) =>
      old.ink != ink || old.number != number || old.total != total;
}

class _InkCaptionPaper extends CustomPainter {
  const _InkCaptionPaper(this.paper);
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path();

    // A folded strip like the caption at the top of a printed panel.
    path
      ..moveTo(1, 3)
      ..lineTo(w - 2, 0)
      ..lineTo(w - 9, h - 2)
      ..lineTo(4, h)
      ..close();
    canvas.drawPath(
      path.shift(const Offset(1.5, 2)),
      Paint()..color = SundayInkPaint.ink,
    );
    canvas.drawPath(
      path,
      Paint()..color = Color.lerp(paper, const Color(0xfffffae9), .81)!,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = SundayInkPaint.ink
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_InkCaptionPaper oldDelegate) =>
      paper != oldDelegate.paper;
}

class PlayIconButton extends StatelessWidget {
  static const double extent = 48;

  const PlayIconButton({
    super.key,
    required this.art,
    required this.label,
    required this.icon,
    required this.onPressed,
  });
  final SceneArt art;
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ink = art.parade ? SundayInkPaint.ink : art.ink;
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      constraints: const BoxConstraints.tightFor(width: extent, height: extent),
      padding: EdgeInsets.zero,
      icon: Container(
        width: 33,
        height: 33,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: art.parade ? art.paper : art.paper.withValues(alpha: .74),
          border: Border.all(
            color: art.parade ? ink : ink.withValues(alpha: .46),
            width: art.parade ? 2 : .9,
          ),
          boxShadow: art.parade
              ? [BoxShadow(color: ink, offset: const Offset(1, 2))]
              : null,
        ),
        child: Icon(icon, size: art.parade ? 21 : 17, color: ink),
      ),
    );
  }
}
