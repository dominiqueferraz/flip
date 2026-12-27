import 'dart:collection';
import 'dart:io';
import 'dart:math';

import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/mechanics/fault_lines.dart';
import 'package:beam_blips/mechanics/furnace.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter_test/flutter_test.dart';

// The player can set either mirror angle at each contact. A clear is independent
// of the awards, but the clock, floor, shield, shaft and swivel states persist.
typedef _Position = (Cell, Cell, bool, int, int, bool, bool, int);

void main() async {
  final chapters = await loadCatalog((path) => File(path).readAsString());
  final boards = [
    for (final chapter in chapters)
      for (final level in chapter.levels)
        if (chapter.id == 'color' ||
            level.rows.join().contains(RegExp('[abABIV]')))
          level,
  ];
  test('Color and all sixteen returning boards use tint routes', () {
    expect(boards, hasLength(36));
  });

  for (final level in boards) {
    test('${level.id} makes the player choose a lane before changing tint', () {
      var run = Run(level);
      while (!level.mirrors.containsKey(run.targetCell)) {
        run = run.advance();
        expect(run.beat, lessThan(level.height));
        final p = run.position;
        expect('abAB'.contains(level.rows[p.y][p.x]), isFalse);
        expect(run.bounced, isFalse);
        expect(run.collision, isNull);
      }
      expect(run.beat + 1, greaterThanOrEqualTo(3));
      // Each turn leads to a piece, including pickups that need a later
      // visit. An empty trip to the edge gives the player no such choice.
      for (final turn in [run.advance(), (run..flip()).advance()]) {
        var p = turn.targetCell;
        while (level.contains(p) && level.rows[p.y][p.x] == '.') {
          p += turn.direction;
        }
        expect(level.contains(p), isTrue);
        expect(level.rows[p.y][p.x], isNot('#'));
      }
    });

    test('${level.id} requires every tint change and bar even above par', () {
      final rings = <Cell>{}, bars = <Cell>{};
      for (var y = 0; y < level.height; y++) {
        for (var x = 0; x < level.width; x++) {
          final tile = level.rows[y][x];
          if ('ab'.contains(tile)) rings.add(Cell(x, y));
          if ('AB'.contains(tile)) bars.add(Cell(x, y));
        }
      }
      expect(level.bitTints.keys, unorderedEquals(level.bits));
      expect(level.bits, isNotEmpty);
      expect(level.canFinishWithoutStars, isTrue);
      expect(rings, isNotEmpty);
      expect(bars, isNotEmpty);
      final studio = level.studio;
      var period = 1;
      final furnace = level.mechanic.piece<Furnace>();
      for (final cycle in [
        for (final beam in studio.beams) beam.period,
        for (final stamp in studio.stamps.values) stamp.period,
        for (final gate in level.gates.values) gate.period,
        if (furnace != null)
          for (final vent in furnace.vents.values) vent.period,
      ]) {
        period = period * cycle ~/ period.gcd(cycle);
      }
      final pieces = {
        ...rings,
        ...bars,
        ...level.glass,
        ...level.bits,
        ...level.numbered.keys,
        ...level.amber.keys,
        ...studio.shields,
        ...studio.paper,
      };
      final flags = {for (final (i, p) in pieces.indexed) p: 1 << i};
      int mask(Iterable<Cell> cells) =>
          cells.fold(0, (value, p) => value | flags[p]!);
      final changes = mask(rings);
      final required = changes | mask(bars);
      var rejectedBeforeFirstRing = false;
      final rejected = <Cell>{}, missed = <Cell>{};

      _Position position(Run run) => (
        run.position,
        run.direction,
        run.violet,
        run.beat % period,
        mask(run.numberedTaken) |
            mask(run.broken) |
            mask(run.turnedAmber) |
            mask(run.collapsed) |
            mask(run.usedShields),
        run.inverted,
        run.shielded,
        run.mechanic.piece<FaultLines>()?.cleared.single ?? 0,
      );
      final predecessors = <_Position, Set<_Position>>{};
      final finishes = <_Position>[];
      final seen = <(_Position, bool, int, int, int)>{};
      final queue = Queue<(Run, int)>()..add((Run(level), 0));
      final awards = <int>{};
      while (queue.isNotEmpty) {
        final (run, used) = queue.removeFirst();
        final here = position(run);
        // Once over a star limit the exact count cannot affect the result.
        final state = (
          here,
          run.flipped,
          used | mask(run.collected),
          min(run.bounces, level.routeLimit + 1),
          min(run.taps, level.par + 1),
        );
        if (!seen.add(state)) continue;
        // A tap can be deferred until the next mirror, including a rebound.
        final first = run.advance();
        for (final next in [
          first,
          if (level.mirrors.containsKey(first.position))
            (run..flip()).advance(),
        ]) {
          if (next.collision != null) continue;
          if (next.bounced && bars.contains(run.targetCell)) {
            rejected.add(run.targetCell);
            if (used & changes == 0) rejectedBeforeFirstRing = true;
          }
          if (level.bitTints.containsKey(next.position) &&
              !next.collected.contains(next.position)) {
            missed.add(next.position);
          }
          var touched = used;
          if (next.violet != run.violet || bars.contains(next.position)) {
            touched |= flags[next.position]!;
          }
          if (next.won) {
            finishes.add(here);
            expect(touched, required);
            expect(next.taps, greaterThanOrEqualTo(level.par));
            final stars = next.starsAt(Duration.zero);
            if (next.taps == level.par) expect(stars, isNot(7));
            awards.add(stars);
          } else {
            (predecessors[position(next)] ??= {}).add(here);
            queue.add((next, touched));
          }
        }
      }
      // The original chapter has no fatal hazards. Even a wrong turn must
      // have a way back to the well. Later chapters can require a restart.
      if (level.id.startsWith('color-')) {
        final recoverable = <_Position>{};
        while (finishes.isNotEmpty) {
          final p = finishes.removeLast();
          if (recoverable.add(p)) finishes.addAll(predecessors[p] ?? const {});
        }
        expect(
          predecessors.keys.where((p) => !recoverable.contains(p)),
          isEmpty,
        );
      }
      expect(
        rejectedBeforeFirstRing,
        isTrue,
        reason: 'The first violet ring must be a choice on the way to the bar',
      );
      expect(rejected, bars, reason: 'Each bar must reject a wrong tint');
      expect(
        missed,
        level.bits,
        reason: 'Every pickup must be reachable in the wrong tint',
      );
      expect(level.challenges, hasLength(3));
      expect(awards, contains(0), reason: 'No award should be automatic');
      for (final star in [1, 2, 4]) {
        expect(awards.any((stars) => stars & star != 0), isTrue);
      }
    });
  }
}
