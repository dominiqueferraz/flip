import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'game_controls.dart';
import 'levels.dart';

/// The controls stay fixed. Only the reading area scrolls when a window
/// gets short or the player increases the text size.
class CompanionPanel extends StatelessWidget {
  const CompanionPanel({
    super.key,
    required this.art,
    required this.chapter,
    required this.number,
    required this.total,
    required this.title,
    required this.goal,
    required this.level,
    required this.earned,
    required this.onPause,
    required this.playSurface,
    required this.status,
    required this.controls,
  });

  final SceneArt art;
  final String chapter, title, goal;
  final Level level;
  final int earned, number, total;
  final VoidCallback onPause;
  final Widget playSurface, status;
  final List<Widget> controls;

  Widget _illustration(double size) {
    final image = Image.asset(
      !art.parade
          ? art.zenEmblem
          : art.setting == null
          ? 'assets/art/covers/pocket.webp'
          : art.detailArt,
      width: art.parade
          ? (art.setting == null ? size * 525 / 495 : size)
          : size * 1.3,
      height: size,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    if (!art.parade) return image;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(border: Border.all(color: art.ink, width: 2)),
      child: image,
    );
  }

  Widget _target(int index, String label) {
    final filled = (earned & (1 << index)) != 0;
    return Semantics(
      excludeSemantics: true,
      label:
          '${spellOutSeconds(label)}, ${filled ? "star earned" : "star not earned"}',
      child: Row(
        children: [
          Icon(
            filled ? Icons.star_rounded : Icons.star_border_rounded,
            color: filled ? art.amber : art.ink,
            size: 26,
          ),
          const SizedBox(width: 10),
          Flexible(child: Text(label)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ink = art.ink;
    final comic = art.parade;
    final rule = IgnorePointer(
      child: Divider(
        color: ink.withValues(alpha: comic ? 1 : .32),
        height: 1,
        thickness: comic ? 2 : 1,
      ),
    );
    return LayoutBuilder(
      builder: (context, space) {
        final roomy = space.maxHeight >= 700;
        final short = space.maxHeight < 490;
        final gap = roomy ? 16.0 : (level.insane ? 6.0 : 10.0);
        final targets = level.challengesFor(ink: comic);
        final count = [
          for (var i = 0; i < targets.length; i++)
            if ((earned & (1 << i)) != 0) i,
        ].length;
        return Material(
          color: art.dialogPaper,
          shape: RoundedRectangleBorder(
            side: BorderSide(
              color: comic ? ink : ink.withValues(alpha: .5),
              width: comic ? 3 : 1,
            ),
            borderRadius: BorderRadius.circular(comic ? 8 : 22),
          ),
          clipBehavior: Clip.antiAlias,
          borderOnForeground: true,
          child: DefaultTextStyle(
            textAlign: TextAlign.center,
            style: TextStyle(
              color: ink,
              fontSize: roomy ? 17 : 16,
              fontWeight: comic ? FontWeight.w600 : FontWeight.w500,
            ),
            child: Stack(
              children: [
                // Let the controls take their own taps. Everything else on
                // the paper shares the board's tap and hold behaviour.
                Positioned.fill(child: ExcludeSemantics(child: playSurface)),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: SingleChildScrollView(
                        primary: false,
                        hitTestBehavior: HitTestBehavior.translucent,
                        child: Column(
                          children: [
                            IgnorePointer(
                              child: Container(
                                width: double.infinity,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: gap + 4,
                                ),
                                color: comic ? art.paper : null,
                                child: Column(
                                  children: [
                                    if (!short) ...[
                                      _illustration(
                                        roomy ? 112 : (level.insane ? 56 : 76),
                                      ),
                                      SizedBox(height: gap),
                                    ],
                                    Text(
                                      '${chapter.toUpperCase()}  ·  $number/$total',
                                      semanticsLabel:
                                          '$chapter, level $number of $total',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        letterSpacing: 1.1,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      title,
                                      style: art
                                          .heading(roomy ? 36 : 30)
                                          .copyWith(
                                            fontStyle: comic
                                                ? FontStyle.italic
                                                : FontStyle.normal,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (comic) rule,
                            IgnorePointer(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  18,
                                  comic ? gap + 4 : 0,
                                  18,
                                  gap + 2,
                                ),
                                child: Text(
                                  goal,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            rule,
                            Tooltip(
                              message: 'Pause and view stars',
                              child: Semantics(
                                label: '$count of ${targets.length} stars',
                                container: true,
                                child: InkWell(
                                  onTap: onPause,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: gap + 2,
                                    ),
                                    child: IntrinsicWidth(
                                      child: Column(
                                        spacing: roomy ? 6 : 2,
                                        children: [
                                          for (final (i, label)
                                              in targets.indexed)
                                            _target(i, label),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    rule,
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: gap),
                      child: Column(
                        children: [
                          IgnorePointer(child: status),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: controls,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
