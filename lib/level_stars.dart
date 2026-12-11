import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'levels.dart';

class LevelStars extends StatelessWidget {
  const LevelStars({
    super.key,
    required this.level,
    this.parLabel,
    required this.mask,
    required this.art,
    this.onPause,
    this.doublePace = false,
  });

  final Widget? parLabel;
  final Level level;
  final int mask;
  final SceneArt art;
  final VoidCallback? onPause;
  final bool doublePace;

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
    final label =
        '${earned.where((star) => star).length} of ${challenges.length} stars';
    if (onPause == null) {
      return Semantics(label: label, excludeSemantics: true, child: icons);
    }
    return Tooltip(
      message: 'Pause and view stars',
      child: Semantics(
        label: label,
        value: parLabel == null
            ? null
            : level.insane
            ? '${level.starts.length} balls'
            : doublePace
            ? 'Target ${timedDoublePaceLimit.inSeconds} seconds at double speed'
            : level.timed
            ? 'Target 10 seconds'
            : 'Par: ${level.par}',
        button: true,
        onTap: onPause,
        excludeSemantics: true,
        child: OutlinedButton(
          onPressed: onPause,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.symmetric(horizontal: art.parade ? 6 : 3),
            minimumSize: const Size(48, 48),
            backgroundColor: Colors.transparent,
            side: art.parade ? null : BorderSide.none,
          ),
          child: parLabel == null
              ? FittedBox(fit: BoxFit.scaleDown, child: icons)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [parLabel!, const SizedBox(height: 2), icons],
                ),
        ),
      ),
    );
  }
}
