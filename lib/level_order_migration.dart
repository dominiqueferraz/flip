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

List<Level> levelsBeforeDifficultyAudit(Chapter chapter) {
  final byId = {for (final level in chapter.levels) level.id: level};
  final oldOrder =
      _oldLevelOrder[chapter.id]?.split(' ') ??
      [for (var i = 1; i <= 20; i++) '$i'];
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
