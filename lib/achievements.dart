import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'art.dart';
import 'discoveries.dart';
import 'levels.dart';
import 'level_order_migration.dart';
import 'rules.dart' show finishStar, timedPaceStar, timedTierMask;

enum AchievementGroup {
  chapters('Chapter discoveries'),
  mechanics('Mechanic discoveries'),
  stars('Star milestones'),
  times('Timed milestones'),
  creative('Creative discoveries'),
  completion('Completion'),
  paired('Both editions');

  const AchievementGroup(this.label);
  final String label;
}

class Achievement {
  const Achievement(
    this.id,
    this.group,
    this.title,
    this.description,
    this.count,
    this.target,
  );
  final String id, title, description;
  final AchievementGroup group;
  final int count, target;
  int get seconds => int.parse(id.split('.')[1]);
  bool get earned => count >= target;
}

/// Shelf order within each family. Timed targets are ordered by seconds, then
/// by the number of boards at that cutoff.
int compareAchievements(Achievement a, Achievement b) {
  final family = a.group.index.compareTo(b.group.index);
  if (family != 0) return family;
  if (a.group == AchievementGroup.times) {
    final seconds = a.seconds.compareTo(b.seconds);
    if (seconds != 0) return seconds;
    return a.target.compareTo(b.target);
  }
  if (a.group == AchievementGroup.stars) return a.target.compareTo(b.target);
  return a.title.toLowerCase().compareTo(b.title.toLowerCase());
}

// Lifetime entries reserve bit 3 for a clear, including zero-star timed clears.
const _clearBit = 8;
int _packStars(int stars) => (stars & 7) | ((stars & ~7) << 1);
int _unpackStars(int entry) => (entry & 7) | ((entry >> 1) & ~7);
int _starCount(int mask) {
  var count = 0;
  while (mask > 0) {
    count += mask & 1;
    mask >>= 1;
  }
  return count;
}

String _chapterName(Chapter chapter, PlayStyle style) =>
    SceneArt(style, chapter.id).chapterName(
      style == PlayStyle.zen ? chapter.zenName ?? chapter.name : chapter.name,
    );

class _ChapterProgress {
  _ChapterProgress(this.chapter);
  final Chapter chapter;
  int cleared = 0, stars = 0, pairs = 0, pairedStars = 0;
  int availableStars = 0;
  bool opened = false;
  int get size => chapter.levels.length;
}

class AchievementLedger {
  AchievementLedger(this.settings, this.books);
  final SharedPreferences settings;

  /// Classic, Time and Challenge, in home shelf order.
  final List<List<Chapter>> books;

  int uses(Discovery kind) =>
      settings.getStringList('achievements.uses.${kind.name}')?.length ?? 0;

  bool recordUse(Discovery kind, String board) {
    final key = 'achievements.uses.${kind.name}';
    final boards = settings.getStringList(key) ?? [];
    if (boards.length >= kind.target || boards.contains(board)) return false;
    settings.setStringList(key, [...boards, board]);
    return boards.length + 1 == kind.target;
  }

  bool recordFinish(
    DiscoveryRun attempt,
    Level level,
    PlayStyle style,
    int stars,
    int evidence,
  ) {
    if (level.id.startsWith('playtest-')) return false;
    final key = 'achievements.${style.name}.${level.id}';
    final value = (settings.getInt(key) ?? 0) | _clearBit | _packStars(stars);
    if (settings.getInt(key) != value) settings.setInt(key, value);
    final kind = attempt.kind;
    if (kind == null || evidence == 0) return false;
    if (kind == Discovery.shortcut || kind == Discovery.twoWays) {
      final routeKey = 'achievements.routes.${kind.name}';
      final routes = (settings.getInt(routeKey) ?? 0) | evidence;
      settings.setInt(routeKey, routes);
      if (routes != 3) return false;
    }
    return recordUse(kind, level.id);
  }

  // Reset only clears the playable board's score. Keep legacy lifetime credit
  // before its stars are overwritten, including whether the edition is known.
  void preserveBeforeStarReset(Level level, PlayStyle style) {
    final id = level.id;
    if (level.timed || level.insane) {
      final key = 'achievements.reset.${style.name}.$id';
      if (!settings.containsKey(key)) {
        settings.setInt(key, _edition(level, style));
      }
    } else {
      final key = 'achievements.shared.$id';
      final stars =
          (settings.getInt(key) ?? 0) | (settings.getInt('stars.$id') ?? 0);
      if (stars != 0) settings.setInt(key, stars);
    }
  }

  int _edition(Level level, PlayStyle style) {
    final id = level.id, prefix = style.name;
    final observed = settings.getInt('achievements.$prefix.$id') ?? 0;
    if (!level.timed && !level.insane) return observed;
    final reset = settings.getInt('achievements.reset.$prefix.$id');
    if (reset != null) return observed | reset;
    final scoped = settings.getInt('$prefix.stars.$id');
    final finished = settings.getBool('$prefix.finished.$id') ?? false;
    if (scoped == null && !finished) return observed;
    // An older shared mask could have been copied into a scoped save.
    // Only its additional bits and the actual edition clear have provenance.
    final inherited = settings.getInt('stars.$id') ?? 0;
    var mask = (scoped ?? 0) & ~inherited;
    if (level.timed) {
      // A proven faster tier necessarily earned each slower tier on that run.
      final tiers = mask & timedTierMask;
      mask |= tiers >> 1 | tiers >> 2;
    } else if (scoped != null && scoped & 1 != 0) {
      mask |= 1;
    }
    final clearStars = level.timed ? finishStar | timedPaceStar : finishStar;
    final clear = finished || (scoped ?? 0) & clearStars != 0;
    return observed | _packStars(mask) | (clear ? _clearBit : 0);
  }

  List<Achievement> collection(PlayStyle style) {
    final entries = <Achievement>[];
    final timedBoards = {15: 0, 12: 0, 10: 0};
    final groups = <List<_ChapterProgress>>[];
    const bookNames = ['Classic', 'Time', 'Challenge'];
    for (final (b, chapters) in books.indexed) {
      final book = <_ChapterProgress>[];
      groups.add(book);
      for (final chapter in chapters) {
        final progress = _ChapterProgress(chapter);
        book.add(progress);
        final name = _chapterName(chapter, style);
        for (final level in chapter.levels) {
          final id = level.id,
              zen = _edition(level, PlayStyle.zen),
              ink = _edition(level, PlayStyle.pocket);
          final shared =
              (settings.getInt('stars.$id') ?? 0) |
              (settings.getInt('achievements.shared.$id') ?? 0);
          final available = (1 << level.starCount) - 1;
          final mask = (shared | _unpackStars(zen | ink)) & available;
          progress.availableStars += level.starCount;
          final clearStars = level.timed
              ? finishStar | timedPaceStar
              : finishStar;
          final clear =
              mask & clearStars != 0 ||
              (zen | ink) & _clearBit != 0 ||
              (settings.getBool('finished.$id') ?? false);
          if (clear) progress.cleared++;
          if (clear &&
              (level == chapter.levels.first ||
                  previousDifficultyOpeners.contains(level.id))) {
            progress.opened = true;
          }
          progress.stars += _starCount(mask);
          if (zen & ink & _clearBit != 0) progress.pairs++;
          progress.pairedStars += _starCount(
            _unpackStars(zen & ink) & available,
          );
          if (level.timed) {
            for (final (bit, seconds) in [15, 12, 10].indexed) {
              if (mask & (1 << bit) != 0) {
                timedBoards[seconds] = timedBoards[seconds]! + 1;
              }
            }
          }
        }
        entries.add(
          Achievement(
            'chapter.${chapter.id}',
            AchievementGroup.chapters,
            'Discovered $name',
            progress.opened
                ? '${bookNames[b]} · ${style == PlayStyle.zen ? chapter.levels.first.zenGoal : chapter.levels.first.goal}'
                : '${bookNames[b]} · Clear the opening board.',
            progress.opened ? 1 : 0,
            1,
          ),
        );
      }
    }
    for (final kind in Discovery.values) {
      entries.add(
        Achievement(
          kind.name,
          kind.secret ? AchievementGroup.creative : AchievementGroup.mechanics,
          kind.title,
          kind.description,
          uses(kind),
          kind.target,
        ),
      );
    }
    final all = groups.expand((g) => g).toList();
    int sum(Iterable<int> values) => values.fold(0, (a, b) => a + b);
    final totalStars = sum(all.map((c) => c.stars));
    for (final target in [10, 60, 180, 360, 1080, 1800]) {
      entries.add(
        Achievement(
          'stars.$target',
          AchievementGroup.stars,
          'Earned $target Stars',
          'Earn distinct stars across the three books.',
          min(target, totalStars),
          target,
        ),
      );
    }
    for (final tier in timedBoards.entries) {
      for (final target in [1, 5, 20]) {
        entries.add(
          Achievement(
            'time.${tier.key}.$target',
            AchievementGroup.times,
            'Cleared $target ${target == 1 ? "Board" : "Boards"} in ≤${tier.key}s',
            'Reach the exit in ${tier.key} seconds or less on ${target == 1 ? "one board" : "$target distinct boards"}.',
            min(target, tier.value),
            target,
          ),
        );
      }
    }

    void completion(
      String id,
      String title,
      String description,
      int count,
      int target,
    ) {
      entries.add(
        Achievement(
          id,
          AchievementGroup.completion,
          title,
          description,
          min(count, target),
          target,
        ),
      );
    }

    for (final (b, book) in groups.indexed) {
      if (book.isEmpty) continue;
      final name = bookNames[b];
      final levels = sum(book.map((c) => c.size));
      final clears = sum(book.map((c) => c.cleared));
      final stars = sum(book.map((c) => c.stars));
      final chaptersCleared = book.where((c) => c.cleared == c.size).length;
      final nearest = book.reduce((a, c) => a.cleared >= c.cleared ? a : c);
      final brightest = book.reduce(
        (a, c) =>
            a.stars * c.availableStars >= c.stars * a.availableStars ? a : c,
      );
      completion(
        'first.$b',
        'Cleared a $name Chapter',
        'Finish every board in one chapter. Closest: ${_chapterName(nearest.chapter, style)}.',
        nearest.cleared,
        nearest.size,
      );
      completion(
        'perfectFirst.$b',
        'Perfected a $name Chapter',
        'Earn every star in one chapter. Closest: ${_chapterName(brightest.chapter, style)}.',
        brightest.stars,
        brightest.availableStars,
      );
      final halfway = (book.length / 2).ceil();
      completion(
        'half.$b',
        'Cleared $halfway $name Chapters',
        'Finish every board in half the chapters.',
        chaptersCleared,
        halfway,
      );
      completion(
        'clear.$b',
        'Cleared $name',
        'Finish every board in this book.',
        clears,
        levels,
      );
      completion(
        'perfect.$b',
        'Perfected $name',
        'Earn every star in this book.',
        stars,
        sum(book.map((c) => c.availableStars)),
      );
    }
    final total = sum(all.map((c) => c.size));
    completion(
      'all',
      'Cleared All $total Boards',
      'Finish every distinct board across all three books.',
      sum(all.map((c) => c.cleared)),
      total,
    );

    void pair(String id, String title, String description, int n, int target) {
      entries.add(
        Achievement(
          id,
          AchievementGroup.paired,
          title,
          description,
          min(n, target),
          target,
        ),
      );
    }

    final pairs = sum(all.map((c) => c.pairs));
    pair(
      'double',
      'Cleared a Board in Both Editions',
      'Finish the same board in both editions.',
      pairs,
      1,
    );
    for (final perfect in [false, true]) {
      int score(_ChapterProgress c) => perfect ? c.pairedStars : c.pairs;
      int target(_ChapterProgress c) => perfect ? c.availableStars : c.size;
      final best = all.reduce(
        (a, c) => score(a) * target(c) >= score(c) * target(a) ? a : c,
      );
      pair(
        perfect ? 'perfectPair' : 'side',
        perfect
            ? 'Perfected a Chapter in Both Editions'
            : 'Cleared a Chapter in Both Editions',
        '${perfect ? "Earn every star" : "Clear every board"} in one chapter in both editions. '
        '${_chapterName(best.chapter, PlayStyle.zen)} × ${_chapterName(best.chapter, PlayStyle.pocket)}.',
        score(best),
        target(best),
      );
    }
    pair(
      'three',
      'Paired a Chapter in Every Book',
      'Clear a chapter in both editions in each of the three books.',
      groups.where((b) => b.any((c) => c.pairs == c.size)).length,
      3,
    );
    final pairedBooks = groups
        .where((b) => b.isNotEmpty && b.every((c) => c.pairs == c.size))
        .length;
    pair(
      'feature',
      'Cleared a Book in Both Editions',
      'Clear every board of one book in both editions.',
      pairedBooks,
      1,
    );
    pair(
      'editions',
      'Cleared Both Editions',
      'Finish every board in both editions.',
      pairs,
      total,
    );
    return entries;
  }
}
