import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'levels.dart';

class GroupBrowser extends StatelessWidget {
  const GroupBrowser({
    super.key,
    required this.chapters,
    required this.selectedGroup,
    required this.art,
    required this.backLabel,
    required this.onBack,
    required this.onHome,
    required this.onGroup,
    required this.onLevel,
    required this.stars,
    required this.isUnlocked,
  });
  final List<Chapter> chapters;
  final int? selectedGroup;
  final SceneArt art;
  final String backLabel;
  final VoidCallback onBack;
  final VoidCallback? onHome;
  final ValueChanged<int> onGroup, onLevel;
  final int Function(Level) stars;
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

  Widget _entry(SceneArt scene, VoidCallback? action, List<Widget> children) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: Color.lerp(
            scene.paper,
            scene.dark ? const Color(0xff222237) : const Color(0xfffff7e6),
            .60,
          ),
          shape: RoundedRectangleBorder(
            side: BorderSide(
              color: scene.ink.withValues(alpha: scene.parade ? .95 : .45),
              width: scene.parade ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(scene.parade ? 5 : 9),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: action,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  ...children,
                  const SizedBox(width: 5),
                  Icon(
                    action == null ? Icons.lock_outline : Icons.chevron_right,
                    color: scene.ink,
                    semanticLabel: action == null ? 'Locked' : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _group(int i) {
    final group = chapters[i], scene = SceneArt(art.style, group.id);
    final earned = group.levels.fold<int>(0, (sum, l) => sum + _earned(l));
    final total = group.levels.fold<int>(
      0,
      (sum, l) => sum + l.challenges.length,
    );
    return _entry(scene, () => onGroup(i), [
      _artwork(scene, i, 48),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          scene.setting?.name ?? group.name,
          style: _title(scene, 24),
        ),
      ),
      Text(
        '★ $earned/$total',
        semanticsLabel: '$earned of $total stars',
        style: TextStyle(
          color: scene.ink,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    ]);
  }

  Widget _level(Chapter group, int i) {
    final level = group.levels[i], mask = stars(level);
    final marks = [
      for (var n = 0; n < level.challenges.length; n++)
        (mask & (1 << n)) != 0 ? '★' : '☆',
    ].join();
    return _entry(
      art,
      isUnlocked(selectedGroup!, i) ? () => onLevel(i) : null,
      [
        Text(
          (i + 1).toString().padLeft(2, '0'),
          style: TextStyle(color: art.ink, fontSize: 13),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            art.parade ? level.title : level.zenTitle,
            style: _title(art, 21),
          ),
        ),
        Text(
          marks,
          semanticsLabel:
              '${_earned(level)} of ${level.challenges.length} stars',
          style: TextStyle(color: art.ink, fontSize: 16),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final index = selectedGroup, group = index == null ? null : chapters[index];
    final guide = art.parade ? group?.guide : group?.zenGuide;
    final navStyle = OutlinedButton.styleFrom(
      foregroundColor: art.ink,
      backgroundColor: art.paper,
      side: BorderSide(color: art.ink),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
          child: Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded, size: 17),
                style: navStyle,
                label: Text(backLabel),
              ),
              if (onHome != null)
                OutlinedButton.icon(
                  onPressed: onHome,
                  icon: const Icon(Icons.home_outlined, size: 17),
                  style: navStyle,
                  label: const Text('Home'),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            key: PageStorageKey(
              index == null ? 'chapters' : 'levels-${group!.id}',
            ),
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            children: [
              if (group == null) ...[
                Text('Chapters', style: _title(art, 40)),
                const SizedBox(height: 18),
                for (var i = 0; i < chapters.length; i++) _group(i),
              ] else ...[
                Row(
                  children: [
                    _artwork(art, index!, 70),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            art.setting?.name ?? group.name,
                            style: _title(art, 36),
                          ),
                          if (guide != null && guide.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              guide,
                              style: TextStyle(
                                color: art.ink,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('The Finish star unlocks the next level.'),
                const SizedBox(height: 12),
                for (var i = 0; i < group.levels.length; i++) _level(group, i),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
