import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:beam_blips/levels.dart';
import 'package:beam_blips/rules.dart';

import 'audit.dart';

// Arrivals at different phases can have different futures, even with all
// the same headings, pickups and linked mirror angles.
String state(Run r) => [
  r.flipped,
  for (final g in r.level.gates.values) r.beat % g.period,
  for (final b in r.level.studio.beams) r.beat % b.period,
  for (final s in r.level.sweepers) r.beat % s.period,
  r.collected,
  for (final b in r.balls) (b.position, b.direction, b.docked),
].join('|');

bool hasShortcut(Level l, {bool fixedOnly = false}) {
  final q = Queue<Run>()..add(Run(l));
  final seen = <String>{};
  while (q.isNotEmpty) {
    final r = q.removeFirst();
    if (r.collision != null) continue;
    if (r.won) {
      if (r.taps == 0 || r.collected.containsAll(l.bits)) return true;
      continue;
    }
    if (!seen.add(state(r))) continue;
    final next = r.advance();
    q.add(next);
    if (!fixedOnly && r.taps == 0 && contacts(r, next).isNotEmpty) {
      q.add((r..flip()).advance());
    }
  }
  return false;
}

// Tap windows start just after the last contact. Retain the middle beat
// of windows at least three beats wide, including on the detour.
Json? safeDetour(Level l) {
  final q = Queue<(Run, int, List<int>)>()..add((Run(l), 0, const []));
  final seen = <String>{};
  while (q.isNotEmpty && seen.length < 20000) {
    final (r, start, taps) = q.removeFirst();
    if (r.collision != null) continue;
    if (r.won) {
      if (r.collected.containsAll(l.bits)) return replay(l, taps, r.beat);
      continue;
    }
    if (r.beat >= 60 ||
        !seen.add('${state(r)}|${(r.beat - start).clamp(0, 2)}')) {
      continue;
    }
    final next = r.advance();
    final hit = contacts(r, next).isNotEmpty;
    q.add((next, hit ? next.beat : start, taps));
    if (hit && r.beat - start >= 2) {
      r.flip();
      q.add((r.advance(), next.beat, [...taps, (start + r.beat) ~/ 2]));
    }
  }
  return null;
}

Iterable<Json> candidates(Json board, Json fixture) sync* {
  final source = Level(board);
  if (!source.hasBonusPickup || source.par != 1 || source.bits.length != 1) {
    throw ArgumentError(
      'Expected a one-tap Challenge board with a bonus pickup',
    );
  }
  final window = (fixture['windows'] as List).single as List;
  final beat = fixture['beat'] as int;
  final tap = fixture['taps'][0] as int;
  final original = replay(source, [tap], beat);
  final pickup = source.bits.single;
  // Put a mirror where a well used to be, then relocate the well and bonus.
  for (final pivot in source.exits) {
    for (final tile in ['/', r'\']) {
      final rows = [...source.rows];
      void put(Cell p, String t) =>
          rows[p.y] = rows[p.y].replaceRange(p.x, p.x + 1, t);
      put(pivot, tile);
      put(pickup, '.');
      final empty = [
        for (var y = 0; y < rows.length; y++)
          for (var x = 0; x < rows[y].length; x++)
            if (rows[y][x] == '.') Cell(x, y),
      ];
      for (final well in empty) {
        put(well, 'E');
        final base = Level({...board, 'rows': rows});
        bool preserved(int input) {
          var r = Run(base);
          while (!r.won && r.collision == null && r.beat < beat) {
            if (r.beat == input) r.flip();
            r = r.advance();
          }
          return r.beat == beat && r.won && r.bounces == 0;
        }

        if ([for (int i = window.first; i <= window.last; i++) i]
                .every(preserved) &&
            !hasShortcut(base, fixedOnly: true)) {
          for (final bit in empty) {
            if (bit == well) continue;
            put(bit, 'o');
            final draft = {
              ...board,
              'id':
                  'draft-${source.id}-${pivot.x}-${pivot.y}-${tile == '/' ? 1 : 2}-${well.x}-${well.y}-${bit.x}-${bit.y}',
              'rows': [...rows],
            };
            put(bit, '.');
            final l = Level(draft);
            final direct = replay(l, [tap], beat);
            if (direct['turns'].toString() != original['turns'].toString() ||
                hasShortcut(l)) {
              continue;
            }
            final bonus = safeDetour(l);
            if (bonus == null || bonus['beat'] > 3 * beat) continue;
            final audit = Audit(l)..probe();
            yield {
              'board': draft,
              'direct': direct,
              'bonus': bonus,
              'everyContact': audit.witnesses['everyContact'],
              'periodic': audit.witnesses['periodic'],
              'sampleWins': audit.successes,
            };
          }
        }
        put(well, '.');
      }
    }
  }
}

void main(List<String> args) {
  final id = args.isEmpty ? 'insane-4-9' : args.single;
  final chapters = jsonDecode(
    File('assets/chapters/insane.json').readAsStringSync(),
  ) as List;
  final board =
      chapters
              .expand((c) => c['levels'] as List)
              .singleWhere((b) => b['id'] == id)
          as Json;
  // Reproduce the original free pickup even after shipping its replacement.
  if (args.isEmpty) {
    board['rows'] = [
      '......',
      '......',
      './.E..',
      'E..o..',
      '.^.v..',
      '......',
      r'.E...\',
      '......',
      '/../.^',
    ];
  }
  final fixture =
      jsonDecode(
            File('test/fixtures/insane_routes.json').readAsStringSync(),
          )[id]
          as Json;
  for (final result in candidates(board, fixture)) {
    stdout.writeln(jsonEncode(result));
  }
}
