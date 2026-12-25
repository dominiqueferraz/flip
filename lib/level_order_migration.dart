import 'levels.dart';

// Catalog order immediately before the difficulty audit. Keep the stable IDs
// so an old clear still grants access to the board that used to follow it.
const _oldLevelOrder = {
  'flip': '1 2 12 16 4 5 3 9 8 19 13 6 7 15 10 11 17 18 14 20',
  'glass': '1 17 5 14 6 10 3 2 16 4 9 8 12 19 11 7 15 20 13 18',
  'color': '1 2 3 9 16 13 12 8 4 6 5 14 15 10 19 17 7 18 20 11',
  'traffic': '1 3 10 4 7 5 14 2 8 17 6 12 16 9 18 11 19 13 20 15',
  'swivel': '1 2 7 15 10 19 5 17 4 6 13 16 12 11 20 18 3 9 14 8',
  'trail': '1 5 3 13 17 18 8 10 6 12 2 9 15 4 14 19 7 11 16 20',
  'clockwork': '1 2 3 4 5 15 17 8 9 7 19 10 6 12 14 18 13 16 11 20',
  'fault_lines': '1 4 5 12 3 13 7 18 19 16 11 9 15 17 2 6 14 8 20 10',
  'freight': '1 3 2 5 4 7 9 12 14 8 11 10 13 16 19 17 6 18 15 20',
  'furnace': '1 2 5 10 7 4 14 12 8 13 9 11 15 3 18 17 6 19 16 20',
  'insane-1': '1 2 3 4 5 8 6 7 12 11 10 17 18 13 19 20 14 15 9 16',
  'insane-2': '1 4 5 2 17 13 9 7 8 6 12 15 18 10 3 11 16 19 14 20',
  'insane-3': '1 4 2 7 6 9 11 13 16 15 18 12 3 8 5 10 17 19 14 20',
  'insane-4': '1 4 2 6 9 11 16 13 18 3 7 5 15 10 14 8 12 17 19 20',
  'insane-5': '1 2 9 6 16 13 5 3 7 4 11 8 14 15 10 12 17 19 18 20',
  'insane-6': '1 3 4 2 11 9 12 10 8 7 6 5 14 16 15 13 18 19 17 20',
  'masonry': '1 2 5 4 3 7 6 9 12 8 15 13 11 14 17 16 19 18 10 20',
  'passage': '1 2 paper-1 paper-3 5 6 paper-7 8 9 paper-10 paper-11 paper-12 13 14 paper-15 17 paper-18 19 paper-19 paper-20',
  'switchboard': '1 2 5 4 3 7 11 16 9 8 13 10 19 6 14 12 17 18 15 20',
  'timed-stones': '1 3 2 4 6 7 8 11 15 16 10 19 17 12 14 13 18 9 5 20',
  'timed-terrace': '8 4 5 15 1 2 9 14 11 19 13 3 7 10 6 17 20 12 18 16',
  'timed-pond': '1 2 19 3 15 4 11 20 9 17 8 18 5 7 13 14 12 6 16 10',
  'timed-channels': '6 9 8 12 18 13 1 10 16 2 4 20 15 5 7 19 3 11 17 14',
  'timed-crossing': '16 14 13 11 19 20 4 1 17 3 15 2 12 9 5 8 7 6 18 10',
  'timed-daybreak': '3 8 11 15 4 9 12 2 5 13 6 16 20 7 14 19 18 17 10 1',
};

// Preserve successors from the shipped order even on installs that already
// captured the preceding difficulty audit. IDs are independent of slots.
const _beforeSolutionAudit = {
  'flip': '1 2 12 3 4 5 9 16 19 6 13 8 7 15 10 17 11 18 14 20',
  'glass': '1 17 5 10 2 4 14 16 8 6 12 9 11 3 19 7 15 18 20 13',
  'color': '1 2 3 13 9 16 6 12 8 4 5 14 10 15 19 17 7 18 20 11',
  'traffic': '1 4 3 10 7 2 5 6 8 14 17 12 16 18 9 11 19 13 20 15',
  'swivel': '1 2 7 10 4 5 15 11 19 6 13 17 12 16 20 9 14 18 8 3',
  'trail': '1 5 8 4 2 13 10 17 3 6 9 18 12 14 19 15 7 11 16 20',
  'clockwork': '1 2 4 3 5 15 9 8 19 17 12 7 10 6 14 16 11 18 13 20',
  'fault_lines': '1 5 4 3 13 2 16 6 12 11 9 7 15 18 17 8 19 14 10 20',
  'freight': '1 3 2 5 4 7 9 12 14 8 11 13 10 16 19 18 6 17 15 20',
  'furnace': '1 2 5 4 10 7 14 11 12 13 9 3 15 8 18 6 17 19 16 20',
  'gravity': '1 2 3 9 5 12 18 7 16 20 10 6 4 19 15 11 8 13 17 14',
  'insane-1': '1 2 3 4 5 11 12 8 6 7 10 15 17 18 13 20 19 14 9 16',
  'insane-2': '1 4 5 2 17 9 7 13 15 8 12 18 6 10 3 11 16 20 19 14',
  'insane-3': '1 4 2 11 6 7 9 16 15 13 5 18 12 10 3 8 17 19 14 20',
  'insane-4': '1 6 4 2 9 11 16 13 3 5 18 7 15 14 10 12 8 17 19 20',
  'insane-5': '1 2 9 6 5 3 16 13 7 4 11 8 15 14 12 10 17 19 18 20',
  'insane-6': '1 3 4 2 11 7 12 8 9 6 10 5 16 15 19 14 13 18 17 20',
  'masonry': '2 1 5 4 3 7 6 9 12 11 8 15 13 14 17 16 19 18 10 20',
  'needles': '1 3 4 12 13 2 15 5 16 6 10 7 18 19 9 14 11 17 20 8',
  'passage': '1 2 paper-1 13 19 paper-3 6 paper-18 5 paper-12 paper-10 9 paper-19 paper-20 paper-7 paper-15 14 8 paper-11 17',
  'pulse': '1 2 4 7 16 3 9 19 5 18 15 8 6 12 14 10 20 11 13 17',
  'shield': '1 3 2 5 6 4 15 12 18 17 19 10 16 7 14 13 9 11 20 8',
  'stamp': '1 2 3 5 12 4 7 6 8 9 19 10 15 18 11 16 20 14 13 17',
  'switchboard': '1 2 5 4 3 11 7 16 8 9 13 10 19 6 14 12 17 18 15 20',
  'timed-stones': '1 4 6 7 8 11 16 10 19 12 3 15 13 18 5 2 17 14 9 20',
  'timed-terrace': '8 5 15 14 4 11 1 2 9 7 19 13 3 20 10 17 6 12 18 16',
  'timed-pond': '1 2 19 3 15 11 9 20 5 4 14 17 8 18 7 13 12 6 16 10',
  'timed-channels': '9 7 6 8 12 13 1 19 18 10 16 4 20 2 11 14 15 5 17 3',
  'timed-crossing': '1 16 4 14 3 13 19 20 11 2 15 12 17 9 5 18 7 6 8 10',
  'timed-daybreak': '3 9 8 11 15 4 12 5 2 13 6 16 7 19 20 14 18 10 17 1',
};

// Preserve the successors unlocked before ordered pickups spread across Classic.
const _beforeNumbered = {
  'flip': '1 2 12 3 4 5 9 16 19 8 13 7 15 10 6 11 17 18 14 20',
  'glass': '1 5 17 10 3 2 4 14 16 8 6 12 9 11 18 19 7 15 13 20',
  'color': '1 2 3 13 9 16 6 4 12 14 8 10 17 5 7 18 15 19 20 11',
  'traffic': '1 4 10 2 3 6 5 7 12 8 14 11 17 18 13 16 9 19 20 15',
  'swivel': '1 2 7 10 4 19 5 15 13 17 14 20 11 6 3 16 12 9 8 18',
  'trail': '1 5 8 3 2 18 4 10 17 6 12 13 9 15 19 14 7 11 20 16',
  'masonry': '2 1 3 5 4 6 7 11 12 9 8 13 15 14 16 19 17 10 18 20',
  'fault_lines': '1 3 5 4 7 2 6 9 11 13 12 15 16 17 18 8 19 14 20 10',
  'switchboard': '1 2 4 5 11 3 7 8 9 16 13 12 6 14 17 10 19 15 18 20',
  'freight': '1 3 2 5 7 4 9 12 14 8 11 10 6 16 18 19 15 13 17 20',
  'furnace': '1 2 10 5 14 4 7 11 12 9 3 6 8 17 18 19 13 16 15 20',
  'clockwork': '1 2 4 3 8 10 5 9 6 12 17 19 15 14 11 7 13 16 18 20',
  'needles': '1 3 4 12 2 5 13 15 6 10 19 18 14 7 16 11 20 9 17 8',
  'pulse': '1 2 4 3 9 18 16 19 20 5 14 12 15 7 6 10 8 11 13 17',
  'passage': '1 2 paper-1 5 13 6 paper-3 paper-10 9 paper-18 19 paper-20 paper-12 paper-15 paper-7 14 paper-11 paper-19 8 17',
  'gravity': '1 2 3 6 5 4 9 18 12 11 8 13 19 7 20 15 16 17 10 14',
  'shield': '1 3 2 5 6 4 12 15 18 19 10 20 7 13 17 9 14 11 8 16',
  'stamp': '1 2 3 4 5 9 12 6 10 8 15 19 16 11 18 7 20 14 13 17',
};

List<Level> levelsBeforeNumbered(Chapter chapter) =>
    _inOrder(chapter, _beforeNumbered);

List<Level> levelsBeforeSolutionAudit(Chapter chapter) =>
    _inOrder(chapter, _beforeSolutionAudit);

List<Level> levelsBeforeDifficultyAudit(Chapter chapter) =>
    _inOrder(chapter, _oldLevelOrder);

List<Level> _inOrder(Chapter chapter, Map<String, String> order) {
  final byId = {for (final level in chapter.levels) level.id: level};
  final oldOrder =
      order[chapter.id]?.split(' ') ?? [for (var i = 1; i <= 20; i++) '$i'];
  final levels = [
    for (final suffix in oldOrder)
      ?byId[int.tryParse(suffix) == null ? suffix : '${chapter.id}-$suffix'],
  ];
  return levels.length == chapter.levels.length ? levels : chapter.levels;
}

// These chapters start with a more forgiving board after the audit.
// Clears of the previous openers still count toward their discoveries.
const previousDifficultyOpeners = {
  'masonry-1',
  'timed-channels-6',
  'timed-crossing-16',
};
