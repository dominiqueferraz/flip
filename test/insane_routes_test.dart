import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter_test/flutter_test.dart';

List<Run> replay(Level level, List<int> taps, int beats) {
  final states = [Run(level)];
  while (states.last.beat < beats) {
    final run = states.last;
    if (taps.contains(run.beat)) run.flip();
    states.add(run.advance());
  }
  return states;
}

List<Object> ballState(Run run) => [
  for (final b in run.balls) (b.position, b.direction, b.docked, b.bounced),
];

bool canClearBelowPar(Level level) {
  final pending = [Run(level)];
  final cheapest = <String, int>{};
  while (pending.isNotEmpty) {
    final run = pending.removeLast();
    if (run.bounces > 0) continue;
    if (run.won) return true;
    // Challenge boards have no clock-driven pieces. After a repeated state,
    // only a cheaper arrival can improve a solution.
    final pickups = run.collected.map((p) => p.y * level.width + p.x).toList()
      ..sort();
    final key = '${ballState(run)}:${run.flipped}:$pickups';
    if ((cheapest[key] ?? level.par) <= run.taps) continue;
    cheapest[key] = run.taps;
    pending.add(run.advance());
    if (run.taps + 1 < level.par &&
        run.balls.any(
          (b) =>
              !b.docked && level.mirrors.containsKey(b.position + b.direction),
        )) {
      // A flip between two contacts can be deferred to the next arrival.
      run.flip();
      pending.add(run.advance());
    }
  }
  return false;
}

void checkFinale(Level level, List<Run> states, List<List<int>> windows) {
  final turns = List.generate(3, (i) => [states.first.balls[i].direction]);
  final arrivals = <int, Set<int>>{};
  final visits = <Cell, List<(int, bool)>>{};
  var sharedAtOppositeAngles = false;
  for (var t = 1; t < states.length; t++) {
    final prev = states[t - 1], next = states[t];
    for (var i = 0; i < 3; i++) {
      final b = next.balls[i];
      if (prev.balls[i].direction == b.direction) continue;
      turns[i].add(b.direction);
      (arrivals[t] ??= {}).add(i);
      final previous = visits[b.position] ??= [];
      sharedAtOppositeAngles |= previous.any(
        (v) => v.$1 != i && v.$2 != prev.flipped,
      );
      previous.add((i, prev.flipped));
    }
  }
  final leaders = <int>{};
  for (final window in windows) {
    final due = arrivals[window.last + 1]!;
    if (due.length == 1) leaders.add(due.single);
  }
  // Two tap windows bound the period of any constant-rate tapping pattern.
  // In the finale no single period fits every pair: holding an angle matters.
  var minimumPeriod = 0.0, maximumPeriod = double.infinity;
  for (var i = 0; i < windows.length; i++) {
    for (var j = i + 1; j < windows.length; j++) {
      final beats = j - i;
      minimumPeriod = max(
        minimumPeriod,
        (windows[j].first - (windows[i].last + 1)) / beats,
      );
      maximumPeriod = min(
        maximumPeriod,
        (windows[j].last + 1 - windows[i].first) / beats,
      );
    }
  }
  expect(minimumPeriod, greaterThan(maximumPeriod), reason: level.id);
  expect(leaders.length, 3, reason: level.id);
  expect(turns.every((line) => line.length >= 4), isTrue, reason: level.id);
  expect(
    turns.map((line) => line.join()).toSet(),
    hasLength(3),
    reason: level.id,
  );
  expect(sharedAtOppositeAngles, isTrue, reason: level.id);
  expect(canClearBelowPar(level), isFalse, reason: level.id);
}

void main() {
  test('every Challenge route gives each flip at least three playable beats', () async {
    final chapters = await loadInsaneBook((path) => File(path).readAsString());
    final fixtures = jsonDecode(
      await File('test/fixtures/insane_routes.json').readAsString(),
    ) as Json;
    final layouts = <String>{};
    expect(chapters.length, 6);
    for (final (index, chapter) in chapters.indexed) {
      expect(chapter.id, 'insane-${index + 1}');
      expect(chapter.levels.length, 20);
      var lastPar = 0;
      for (final level in chapter.levels) {
        expect(level.insane, isTrue, reason: level.id);
        expect(layouts.add(level.rows.join('\n')), isTrue, reason: level.id);
        expect(Run(level).balls.length, index < 3 ? 2 : 3, reason: level.id);
        final route = fixtures.remove(level.id) as Json;
        final taps = (route['taps'] as List).cast<int>();
        final windows = [
          for (final w in route['windows'] as List) (w as List).cast<int>(),
        ];
        expect(windows, hasLength(taps.length));
        expect(taps.length, level.par);
        final states = replay(level, taps, route['beat'] as int);
        expect(
          states.take(states.length - 1).every((r) => !r.won),
          isTrue,
          reason: level.id,
        );
        expect(states.last.won, isTrue, reason: level.id);
        expect(states.last.balls.every((b) => b.docked), isTrue);
        final direct = states.last.starsAt(Duration.zero);
        expect(direct, 15, reason: level.id);
        // A bank route separates the par award from a clean finish.
        final bank = route['bankRoute'] as Json?;
        if (bank != null) {
          final states = replay(
            level,
            (bank['taps'] as List).cast<int>(),
            bank['beat'],
          );
          expect(
            states.take(states.length - 1).any((s) => s.won),
            isFalse,
            reason: level.id,
          );
          expect(states.last.starsAt(Duration.zero) & 12, 8, reason: level.id);
        }
        final detour = route['pickupRoute'] as Json?;
        expect(detour != null, level.hasBonusPickup, reason: level.id);
        if (detour != null) {
          final bonusTaps = (detour['taps'] as List).cast<int>();
          final bonus = replay(level, bonusTaps, detour['beat'] as int);
          expect(bonus.last.won, isTrue, reason: level.id);
          expect(
            bonus.last.starsAt(Duration.zero) | direct,
            31,
            reason: level.id,
          );
          // Each detour flip can move one beat early or late and rejoin
          // the same route before the next input.
          for (final (i, tap) in bonusTaps.indexed) {
            for (final offset in [-1, 1]) {
              final candidate = [...bonusTaps]..[i] = tap + offset;
              final join = tap + 2;
              final actual = replay(level, candidate, join).last;
              expect(
                ballState(actual),
                ballState(bonus[join]),
                reason: level.id,
              );
              expect(actual.collected, bonus[join].collected, reason: level.id);
            }
          }
        }
        var previousEnd = -1;
        for (final (i, window) in windows.indexed) {
          expect(window.first, greaterThan(previousEnd));
          expect(window.last - window.first, greaterThanOrEqualTo(2));
          expect(taps[i], inInclusiveRange(window.first, window.last));
          previousEnd = window.last;
          // Each disjoint window must rejoin the same complete state before
          // the next one starts. Thus any combination of the tested taps works.
          for (var t = window.first; t <= window.last; t++) {
            final end = window.last + 1;
            final candidate = [...taps]..[i] = t;
            final joined = replay(level, candidate, end).last;
            final expected = states[end];
            expect(
              ballState(joined),
              ballState(expected),
              reason: '${level.id}, tap $i at $t',
            );
            expect(joined.collected, expected.collected);
            expect(joined.bounces, 0);
            expect(joined.collision, isNull);
            expect(joined.taps, i + 1);
            expect(joined.flipped, (i + 1).isOdd);
          }
        }
        expect(level.par, greaterThanOrEqualTo(lastPar), reason: level.id);
        lastPar = level.par;
        if (index == 5) {
          expect(level.par, inInclusiveRange(4, 7));
          checkFinale(level, states, windows);
        }
      }
    }
    expect(fixtures, isEmpty);
  });
}
