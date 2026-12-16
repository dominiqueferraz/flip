import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'levels.dart';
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
    this.timed = false,
    this.doublePace = false,
    this.ballCount,
  });

  final Widget Function(Widget parLabel)? buildStars;
  final SceneArt art;
  final String chapter, title, goal;
  final int number, total, par;
  final bool timed, doublePace;
  final int? ballCount;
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
          shadows: art.insane
              ? const []
              : [
                  for (final dx in [-.8, .8])
                    for (final dy in [-.8, .8])
                      Shadow(
                        color: edge,
                        offset: Offset(dx, dy),
                        blurRadius: 1,
                      ),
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
    final target = ballCount != null
        ? '$ballCount balls'
        : doublePace
        ? '2× target ${timedDoublePaceLimit.inSeconds}s'
        : timed
        ? 'Target 10s'
        : 'Par: $par';
    final parLabel = Text.rich(
      smallCaps(target, 11),
      semanticsLabel: doublePace
          ? 'Target ${timedDoublePaceLimit.inSeconds} seconds at double speed'
          : timed
          ? 'Target 10 seconds'
          : target,
      style: markStyle,
    );
    final chapterMark = Semantics(
      label: '$chapter, level $number of $total',
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, space) => Row(
          children: [
            ConstrainedBox(
              // Reserve room for the progress marks even at large text sizes.
              constraints: BoxConstraints(maxWidth: space.maxWidth * .68),
              child: Text(chapter.toUpperCase(), style: markStyle),
            ),
            const SizedBox(width: 7),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: CustomPaint(
                  size: Size(total * 8.0 + 3, 9),
                  painter: _ChapterMarks(ink, number, total),
                ),
              ),
            ),
          ],
        ),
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

/// The title and objective each have a full-width line on the printed header.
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
  Widget build(BuildContext context) {
    final enlarged =
        MediaQuery.textScalerOf(context).scale(objectiveFontSize) >
        objectiveFontSize;
    final objective = Text(goal, textAlign: TextAlign.end, style: goalStyle);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(title, maxLines: 1, softWrap: false, style: titleStyle),
        ),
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
    this.large = false,
  }) : text = null,
       selected = null;

  const PlayIconButton.text({
    super.key,
    required this.art,
    required this.label,
    required this.text,
    required this.selected,
    required this.onPressed,
    this.large = false,
  }) : icon = null;

  final SceneArt art;
  final String label;
  final IconData? icon;
  final String? text;
  final bool? selected;
  final bool large;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ink = art.parade ? SundayInkPaint.ink : art.ink;
    final color = selected == true ? art.paper : ink;
    final button = IconButton(
      tooltip: label,
      onPressed: onPressed,
      constraints: BoxConstraints.tightFor(
        width: large ? 56 : extent,
        height: large ? 56 : extent,
      ),
      padding: EdgeInsets.zero,
      icon: Opacity(
        opacity: onPressed == null ? .38 : 1,
        child: Container(
          width: large ? 44 : 33,
          height: large ? 44 : 33,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected == true
                ? ink
                : art.parade
                ? art.paper
                : art.paper.withValues(alpha: .74),
            border: Border.all(
              color: art.parade ? ink : ink.withValues(alpha: .46),
              width: art.parade ? 2 : .9,
            ),
            boxShadow: art.parade
                ? [BoxShadow(color: ink, offset: const Offset(1, 2))]
                : null,
          ),
          child: text == null
              ? Icon(
                  icon,
                  size: large ? 24 : (art.parade ? 21 : 17),
                  color: color,
                )
              : Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      text!,
                      style: TextStyle(
                        color: color,
                        fontSize: large ? 18 : 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
    return selected == null
        ? button
        : Semantics(toggled: selected, child: button);
  }
}
