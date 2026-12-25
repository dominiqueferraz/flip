import 'dart:convert';
import 'dart:io';

import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/route_goal.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() async {
  final chapters = await loadCatalog((path) => File(path).readAsString());
  final routes = jsonDecode(
    File('test/fixtures/level_routes.json').readAsStringSync(),
  ) as Json;
  for (final chapter in chapters.skip(6)) {
    routes.addAll(
      jsonDecode(
        File('test/fixtures/${chapter.id}_routes.json').readAsStringSync(),
      ) as Json,
    );
  }
  test(
    'only the opening three Classic boards give a star just for finishing',
    () {
      for (final (index, level) in chapters.expand((c) => c.levels).indexed) {
        expect(level.canFinishWithoutStars, index >= 3, reason: level.id);
        for (final ink in [false, true]) {
          final goals = level.challengesFor(ink: ink);
          expect(goals.toSet(), hasLength(3), reason: level.id);
          expect(goals.contains('Finish'), index < 3, reason: level.id);
        }
        if (level.routeGoal != null) {
          // Tint boards have their own exhaustive zero-star test.
          final cases = routes[level.id] as List;
          final awards = cases.map((path) => path['stars'] as int);
          expect(awards, contains(0), reason: level.id);
          for (final other in [2, 4]) {
            expect(
              awards.any((mask) => mask.isOdd != (mask & other != 0)),
              isTrue,
              reason: '${level.id} must distinguish star 1 from bit $other',
            );
          }
        }
      }
    },
  );

  test('the eighteen chapters each contain twenty stable board IDs', () {
    expect(chapters.map((c) => c.id), [
      'flip',
      'glass',
      'color',
      'traffic',
      'swivel',
      'trail',
      'masonry',
      'fault_lines',
      'switchboard',
      'freight',
      'furnace',
      'clockwork',
      'needles',
      'pulse',
      'passage',
      'gravity',
      'shield',
      'stamp',
    ]);
    final ids = <String>{};
    for (final c in chapters) {
      expect(c.levels, hasLength(20));
      for (final level in c.levels) {
        expect(ids.add(level.id), isTrue, reason: level.id);
        expect(level.par, greaterThanOrEqualTo(1), reason: level.id);
      }
      if (c.id == 'passage') {
        expect(c.levels.first.id, 'passage-1');
        final iceLesson = c.levels.indexWhere((l) => l.studio.paper.isNotEmpty);
        expect(c.levels[iceLesson].id, 'paper-1');
        expect(c.levels[iceLesson].tutorial, isNotEmpty);
        final firstCombination = c.levels.indexWhere(
          (l) => l.studio.passages.isNotEmpty && l.studio.paper.isNotEmpty,
        );
        expect(firstCombination, greaterThan(iceLesson));
        continue;
      }
      expect(
        c.levels.map((l) => l.id),
        unorderedEquals([for (var i = 1; i <= 20; i++) '${c.id}-$i']),
      );
    }
  });
  test('studio chapters teach their own pieces before the mixed courses', () {
    final introduced = <String>{};
    for (final chapter in chapters.skip(12)) {
      introduced.add(chapter.id);
      for (final (index, level) in chapter.levels.indexed) {
        final tiles = level.studio;
        expect(tiles.chapterIds, contains(chapter.id), reason: level.id);
        expect(
          tiles.chapterIds.where((id) => !introduced.contains(id)),
          isEmpty,
          reason: level.id,
        );
        expect(tiles.fixtures.every(level.contains), isTrue, reason: level.id);
        for (final beam in tiles.beams) {
          expect(beam.cells.every(level.contains), isTrue, reason: level.id);
        }
        if (index == 0) {
          expect(level.tutorial, isNotEmpty, reason: level.id);
          expect(level.zenTutorial, isNotEmpty, reason: level.id);
        }
      }
    }
  });
  test('the easier boards introduce walls, sweepers, and tunnels', () {
    final flip = chapters.singleWhere((c) => c.id == 'flip').levels;
    final traffic = chapters.singleWhere((c) => c.id == 'traffic').levels;
    final swivel = chapters.singleWhere((c) => c.id == 'swivel').levels;
    final wall = flip.firstWhere((l) => l.rows.any((r) => r.contains('#')));
    final sweeper = traffic.firstWhere((l) => l.sweepers.isNotEmpty);
    final tunnel = swivel.firstWhere((l) => l.tunnels.isNotEmpty);
    expect(wall.id, 'flip-12');
    expect(sweeper.id, 'traffic-4');
    expect(tunnel.id, 'swivel-7');
    for (final level in [wall, sweeper, tunnel]) {
      expect(level.tutorial, isNotEmpty);
    }
  });
  test(
    'the playtest loads the three finales with independent save IDs',
    () async {
      final sample = await loadCatalog(
        (path) => File(path).readAsString(),
        playtest: true,
      );
      expect(sample.map((c) => c.levels.single.title), [
        'Keystone',
        'Last Delivery',
        'Clock Tower',
      ]);
      for (final c in sample) {
        expect(c.levels.single.id, 'playtest-${c.id}-20');
        expect(
          c.levels.single.rows,
          chapters.singleWhere((g) => g.id == c.id).levels.last.rows,
        );
      }
    },
  );
  test('a blocked wrap rebounds without spending an edge crossing', () {
    final level = Level({
      'id': 'blocked-wrap',
      'title': 'Blocked wrap',
      'goal': 'Reach the well.',
      'rows': ['<E#'],
      'par': 0,
      'wrap': true,
      'wrapLimit': 0,
    });
    final run = Run(level).advance().advance();
    expect(run.bounces, 1);
    expect(run.edgeCrossings, 0);
    expect(run.starsAt(Duration.zero), 7);
  });
  test('crossing a passage outlet keeps the bypass star', () {
    final level = Level({
      'id': 'outlet',
      'title': 'Outlet',
      'goal': 'Reach the well.',
      'rows': ['>.E.'],
      'par': 0,
      'avoidTransfers': true,
      'passages': [
        {
          'in': [3, 0],
          'out': [1, 0],
        },
      ],
    });
    final run = Run(level).advance().advance();
    expect(run.usedTransfer, isFalse);
    expect(run.starsAt(Duration.zero), 7);
  });
  test('a mismatched bit stays until the matching light returns', () {
    final level = Level({
      'id': 'tints',
      'title': 'Tints',
      'goal': 'Take the bits',
      'rows': ['>VbIa'],
      'need': 'bits',
      'par': 0,
    });
    var run = Run(level);
    run = run.advance();
    expect(run.collected, isEmpty);
    run = run.advance().advance();
    expect(run.violet, isTrue);
    expect(run.collected, isEmpty);
    run = run.advance().advance().advance();
    expect(run.violet, isFalse);
    expect(run.collected, {const Cell(3, 0)});
    run = run.advance().advance();
    expect(run.won, isTrue);
    expect(run.collected, level.bits);
  });
  test('a wrapped edge bounce returns to the same mirror pivot', () {
    final level = Level({
      'id': 'edge',
      'title': 'Edge',
      'goal': 'Reach the exit.',
      'par': 0,
      'wrap': true,
      'rows': [r'\..#', '>..E'],
    });
    final run = Run(level)
      ..position = const Cell(0, 0)
      ..direction = const Cell(-1, 0);
    final next = run.advance();
    expect(next.bounced, isTrue);
    expect(run.lightAt(next, .75).x, -.25);
    expect(run.lightAt(next, 1), run.position);
    expect(next.direction, const Cell(0, 1));
  });
  for (final (id, tapBeat, crashBeat, crash) in [
    ('traffic-2', 3, 9, Collision.sweeper),
    ('trail-4', 8, 17, Collision.trail),
  ]) {
    test('$id hits the reference hazard on beat $crashBeat', () {
      final level = chapters
          .expand((c) => c.levels)
          .singleWhere((l) => l.id == id);
      var run = Run(level);
      while (run.beat < crashBeat) {
        expect(run.collision, isNull);
        if (run.beat == tapBeat) run.flip();
        run = run.advance();
      }
      expect(run.collision, crash);
      expect(run.starsAt(Duration.zero), 0);
    });
  }
  for (final chapter in chapters) {
    for (final l in chapter.levels) {
      test('${l.id} clears the portrait par and challenge routes', () {
        final cases = routes[l.id] as List;
        expect(cases.first['taps'], hasLength(l.par));
        var earned = 0;
        for (final route in cases) {
          var run = Run(l);
          int? firstBounceCount, lastBounceCount, plainBeforeOne;
          for (var beat = 0; beat < route['beat']; beat++) {
            expect(run.won, isFalse);
            if ((route['taps'] as List).contains(beat)) run.flip();
            final next = run.advance();
            if (l.mirrors.containsKey(next.position) ||
                l.amber.containsKey(next.position) ||
                next.mechanic.mirrorAt(next.position, next.beat) != null) {
              expect(
                run.lightAt(next, 1),
                next.position,
                reason: '${l.id} beat ${next.beat}',
              );
            }
            if (next.numberedTaken.length > run.numberedTaken.length) {
              firstBounceCount ??= next.bounces;
              lastBounceCount = next.bounces;
              plainBeforeOne ??= run.collected.length;
            }
            run = next;
            expect(run.collision, isNull);
          }
          expect(run.won, isTrue);
          final stars = run.starsAt(Duration.zero);
          expect(stars, route['stars']);
          if (l.routeGoal == RouteGoal.cleanSequence) {
            expect(stars.isOdd, firstBounceCount == lastBounceCount);
          }
          if (l.routeGoal == RouteGoal.pickupsBeforeOne) {
            expect(stars.isOdd, plainBeforeOne == l.bits.length);
          }
          earned |= stars;
        }
        expect(earned, 7);
      });
    }
  }
}
