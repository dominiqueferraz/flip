import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'levels.dart';

class LevelStars extends StatelessWidget {
  const LevelStars({
    super.key,
    required this.level,
    this.onBoard = false,
    this.parLabel,
    required this.mask,
    required this.art,
    required this.onPressed,
  });

  final bool onBoard;
  final Widget? parLabel;
  final Level level;
  final int mask;
  final SceneArt art;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final challenges = level.challenges;
    final earned = [
      for (var i = 0; i < challenges.length; i++) (mask & (1 << i)) != 0,
    ];
    final icons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final filled in earned)
          Icon(
            filled ? Icons.star_rounded : Icons.star_border_rounded,
            color: filled ? art.amber : art.ink,
            size: 20,
          ),
      ],
    );
    return Tooltip(
      message: 'Show star requirements',
      child: Semantics(
        label:
            '${earned.where((star) => star).length} of ${challenges.length} stars',
        value: parLabel == null
            ? null
            : level.insane
            ? '${level.starts.length} balls'
            : level.timed
            ? 'Target 10 seconds'
            : 'Par: ${level.par}',
        button: true,
        onTap: onPressed,
        excludeSemantics: true,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            minimumSize: const Size(48, 48),
            backgroundColor: onBoard || art.parade
                ? Colors.transparent
                : art.paper.withValues(alpha: .90),
          ),
          child: parLabel == null
              ? icons
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [parLabel!, const SizedBox(height: 2), icons],
                ),
        ),
      ),
    );
  }
}
