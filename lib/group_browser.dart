import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'levels.dart';
import 'level_stars.dart';

class GroupBrowser extends StatelessWidget {
  const GroupBrowser({
    super.key,
    required this.chapters,
    required this.bookName,
    required this.initialIndex,
    required this.selectedGroup,
    required this.art,
    required this.backLabel,
    required this.onBack,
    required this.onHome,
    required this.onGroup,
    required this.onLevel,
    required this.stars,
    required this.onStars,
    required this.isUnlocked,
  });
  final List<Chapter> chapters;
  final String bookName;
  final int initialIndex;
  final int? selectedGroup;
  final SceneArt art;
  final String backLabel;
  final VoidCallback onBack;
  final VoidCallback? onHome;
  final ValueChanged<int> onGroup, onLevel;
  final int Function(Level) stars;
  final ValueChanged<Level> onStars;
  final bool Function(int group, int index) isUnlocked;

  TextStyle _title(SceneArt scene, double size) => TextStyle(
    color: scene.ink,
    fontFamily: scene.headingFont,
    fontSize: size,
    height: 1.06,
    fontStyle: scene.parade ? FontStyle.italic : FontStyle.normal,
    fontWeight: scene.parade ? FontWeight.w900 : FontWeight.w500,
  );

  // Stored bits identify the individual challenges a player has earned.
  int _earned(Level level) {
    final mask = stars(level);
    return [for (var i = 0; i < level.challenges.length; i++) (mask >> i) & 1]
        .fold(0, (sum, bit) => sum + bit);
  }

  Widget _star(bool earned, Color ink, {double size = 20}) => Icon(
    earned ? Icons.star_rounded : Icons.star_border_rounded,
    color: ink,
    size: size,
  );

  Widget _artwork(SceneArt scene, int index, double size) {
    if (!scene.parade) {
      return Image.asset(
        scene.zenEmblem,
        width: size,
        height: size,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      );
    }
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(
              scene.setting == null ? scene.backdrop : scene.detailArt,
            ),
            fit: BoxFit.cover,
          ),
          border: Border.all(color: scene.ink, width: 2),
        ),
        child: Text(
          (index + 1).toString().padLeft(2, '0'),
          style: _title(scene, 29).copyWith(backgroundColor: scene.paper),
        ),
      ),
    );
  }

  Widget _zenEntry(
    Color paper,
    Color ink,
    VoidCallback? action,
    List<Widget> children,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: paper,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: ink.withValues(alpha: .45)),
        borderRadius: BorderRadius.circular(9),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: action,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              ...children,
              Icon(
                action == null ? Icons.lock_outline : Icons.chevron_right,
                color: ink,
                semanticLabel: action == null ? 'Locked' : null,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _fittedTitle(String title, TextStyle style) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(title, maxLines: 1, softWrap: false, style: style),
  );

  Widget _inkTile({
    required SceneArt scene,
    required int index,
    required String title,
    required Widget score,
    required VoidCallback? onTap,
    String? illustration,
  }) {
    final ink = scene.ink;
    return Material(
      color: const Color(0xfffff8e9),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: ink, width: 2),
        borderRadius: BorderRadius.circular(6),
      ),
      borderOnForeground: true,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Ink(
                decoration: BoxDecoration(
                  color: scene.paper,
                  image: illustration == null
                      ? null
                      : DecorationImage(
                          image: AssetImage(illustration),
                          fit: BoxFit.cover,
                          alignment: Alignment.bottomRight,
                        ),
                  border: Border(bottom: BorderSide(color: ink, width: 2)),
                ),
                padding: const EdgeInsets.all(10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.topLeft,
                        child: Text(
                          (index + 1).toString().padLeft(2, '0'),
                          style: _title(scene, illustration == null ? 42 : 28)
                              .copyWith(
                                backgroundColor: illustration == null
                                    ? null
                                    : scene.paper,
                              ),
                        ),
                      ),
                    ),
                    if (onTap == null)
                      Icon(
                        Icons.lock_outline,
                        color: ink,
                        size: 18,
                        semanticLabel: 'Locked',
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) => FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: constraints.maxWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _fittedTitle(title, _title(scene, 22)),
                          const SizedBox(height: 4),
                          score,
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
    );
  }

  Widget _group(int i) {
    final group = chapters[i], scene = SceneArt(art.style, group.id);
    final earned = group.levels.fold<int>(0, (sum, l) => sum + _earned(l));
    final total = group.levels.fold<int>(
      0,
      (sum, l) => sum + l.challenges.length,
    );
    final title = scene.chapterName(
      scene.parade ? group.name : group.zenName ?? group.name,
    );
    final ink = scene.parade ? scene.ink : SceneArt.zenDayInk;
    final score = Semantics(
      label: '$earned of $total stars',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 3,
        children: [
          _star(earned > 0, ink, size: 16),
          Text(
            '$earned/$total',
            style: TextStyle(
              color: ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
    if (scene.parade) {
      return _inkTile(
        scene: scene,
        index: i,
        title: title,
        score: score,
        onTap: () => onGroup(i),
        illustration: scene.setting == null ? scene.backdrop : scene.detailArt,
      );
    }
    final hue = HSLColor.fromColor(scene.paper);
    final paper = hue.withLightness(.88).withSaturation(hue.saturation * .65);
    return _zenEntry(paper.toColor(), ink, () => onGroup(i), [
      _artwork(scene, i, 48),
      const SizedBox(width: 12),
      Expanded(
        child: _fittedTitle(title, _title(scene, 24).copyWith(color: ink)),
      ),
      const SizedBox(width: 6),
      score,
    ]);
  }

  Widget _level(Chapter group, int i) {
    final level = group.levels[i], mask = stars(level);
    final title = art.parade ? level.title : level.zenTitle;
    final score = LevelStars(
      level: level,
      mask: mask,
      art: art,
      onPressed: () => onStars(level),
    );
    final action = isUnlocked(selectedGroup!, i) ? () => onLevel(i) : null;
    if (art.parade) {
      return _inkTile(
        scene: art,
        index: i,
        title: title,
        score: score,
        onTap: action,
      );
    }
    final paper = Color.lerp(
      art.paper,
      art.dark ? const Color(0xff222237) : const Color(0xfffff7e6),
      .60,
    )!;
    return _zenEntry(paper, art.ink, action, [
      Text(
        (i + 1).toString().padLeft(2, '0'),
        style: TextStyle(color: art.ink, fontSize: 13),
      ),
      const SizedBox(width: 12),
      Expanded(child: _fittedTitle(title, _title(art, 21))),
      score,
      const SizedBox(width: 5),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final index = selectedGroup, group = index == null ? null : chapters[index];
    final title = group == null
        ? bookName
        : art.chapterName(
            art.parade ? group.name : group.zenName ?? group.name,
          );
    final titleStyle = _title(art, group == null ? 40 : 36);
    final heading = Semantics(
      header: true,
      child: group == null
          ? Text(title, style: titleStyle)
          : _fittedTitle(title, titleStyle),
    );
    final guide = art.parade ? group?.guide : group?.zenGuide;
    final guideText = guide == null || guide.isEmpty
        ? null
        : Text(
            guide,
            style: TextStyle(
              color: art.ink,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          );
    final count = group == null ? chapters.length : group.levels.length;
    Widget entry(int i) {
      final tile = group == null ? _group(i) : _level(group, i);
      return KeyedSubtree(
        key: ValueKey(group == null ? chapters[i].id : group.levels[i].id),
        child: i == initialIndex ? _OpeningEntry(child: tile) : tile,
      );
    }

    final entries = [for (var i = 0; i < count; i++) entry(i)];
    final navStyle = OutlinedButton.styleFrom(
      foregroundColor: art.ink,
      backgroundColor: art.paper,
      side: BorderSide(color: art.ink),
    );
    final actions = [
      (backLabel, Icons.arrow_back_rounded, onBack),
      if (onHome != null) ('Home', Icons.home_outlined, onHome!),
    ];
    List<Widget> buttons({bool compact = false}) => [
      for (final (label, icon, action) in actions)
        if (compact)
          IconButton.outlined(
            tooltip: label,
            onPressed: action,
            icon: Icon(label == 'Home' ? Icons.home_outlined : icon, size: 20),
            style: navStyle.copyWith(
              minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
            ),
          )
        else
          OutlinedButton.icon(
            onPressed: action,
            icon: Icon(icon, size: 17),
            style: art.parade
                ? navStyle.copyWith(
                    padding: const WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 10),
                    ),
                  )
                : navStyle,
            label: Text(label),
          ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (art.parade)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
            child: LayoutBuilder(
              builder: (context, bounds) {
                // Keep button labels when the title, artwork and actions fit side by side.
                double textWidth(String text, TextStyle style) =>
                    TextPainter.computeWidth(
                      text: TextSpan(text: text, style: style),
                      textDirection: Directionality.of(context),
                      textScaler: MediaQuery.textScalerOf(context),
                    );
                final labelStyle = Theme.of(context).textTheme.labelLarge!;
                final labeledWidth = actions.fold<double>(
                  0,
                  (sum, entry) =>
                      sum + textWidth(entry.$1, labelStyle) + 20 + 17 + 8,
                );
                final compact =
                    textWidth(title, titleStyle) +
                        (group == null ? 0 : 58) +
                        12 +
                        labeledWidth +
                        (actions.length - 1) * 8 >
                    bounds.maxWidth;
                return Row(
                  children: [
                    if (index != null) ...[
                      _artwork(art, index, 48),
                      const SizedBox(width: 10),
                    ],
                    Expanded(child: heading),
                    const SizedBox(width: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: buttons(compact: compact),
                    ),
                  ],
                );
              },
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
            child: Wrap(spacing: 8, children: buttons()),
          ),
          if (group == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: heading,
            ),
        ],
        Expanded(
          child: CustomScrollView(
            key: ValueKey((art.style, bookName, index)),
            slivers: [
              if (!art.parade && group != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                    child: Row(
                      children: [
                        _artwork(art, index!, 70),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              heading,
                              if (guideText != null) ...[
                                const SizedBox(height: 4),
                                guideText,
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (art.parade && guideText != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                    child: guideText,
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                sliver: SliverToBoxAdapter(
                  child: art.parade
                      ? LayoutBuilder(
                          builder: (context, bounds) {
                            final side = (bounds.maxWidth - 10) / 2;
                            return Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final entry in entries)
                                  SizedBox.square(
                                    dimension: side,
                                    child: entry,
                                  ),
                              ],
                            );
                          },
                        )
                      : Column(children: entries),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Each chapter has at most twenty entries. Laying them out together lets us
// reveal the exact card with its actual size and text scale on the first frame.
class _OpeningEntry extends StatefulWidget {
  const _OpeningEntry({required this.child})
    : super(key: const ValueKey('opening-entry'));

  final Widget child;

  @override
  State<_OpeningEntry> createState() => _OpeningEntryState();
}

class _OpeningEntryState extends State<_OpeningEntry> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Scrollable.ensureVisible(
          context,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
