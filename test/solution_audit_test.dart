import 'dart:convert';
import 'dart:io';

import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/audit.dart' as audit;
import '../tool/candidates.dart' as drafts;

void main() {
  Future<String> load(String path) => File(path).readAsString();
  test(
    'a capped search reports uncertainty and an exhausted one finds a bypass',
    () async {
      final chapters = await loadCatalog(load);
      final level = chapters
          .expand((c) => c.levels)
          .singleWhere((l) => l.id == 'traffic-4');
      final partial = audit.Audit(level)..graph(1);
      expect(partial.limits['graph'], 'budget');
      expect(partial.masks, isEmpty);
      final full = audit.Audit(level)..graph(50000);
      final skip = full.witnesses['skip/gate']!;
      expect(skip['beat'], 7);
      expect(skip['events'], isNot(contains('gate')));
      expect(full.masks, contains(0));
      expect(full.masks.fold(0, (a, b) => a | b), 7);
      for (final route in full.witnesses.values) {
        expect(audit.replay(level, route['taps'], route['beat']), route);
      }
    },
  );

  test('replay rejects premature finishes and unused taps', () async {
    final level = (await loadCatalog(load)).first.levels.first;
    expect(() => audit.replay(level, [7], 18), throwsStateError);
    expect(() => audit.replay(level, [7, 19], 17), throwsStateError);
    final full = audit.Audit(level)..graph(50000);
    expect(full.limits['graph'], 'exhausted');
    expect(full.report()['alwaysSeen'], [1]);
    expect(full.masks, containsAll([1, 3, 5, 7]));
  });

  test(
    'cancelled taps preserve policy evidence without creating a star split',
    () async {
      final level = (await loadCatalog(load)).first.levels.first;
      const taps = [0, 1, 7];
      var r = Run(level);
      for (var i = 0; i < 17; i++) {
        if (taps.contains(i)) r.flip();
        r = r.advance();
      }
      final result = audit.Audit(level)..win(r, taps, 'padded');
      expect(result.witnesses['padded']!['stars'], 3);
      expect(result.masks, {7});
      expect(result.witnesses['mask7']!['taps'], [7]);
    },
  );

  test('Rail Switch requires both the inverted shaft and the switch', () async {
    final level = (await loadCatalog(load))
        .expand((c) => c.levels)
        .singleWhere((l) => l.id == 'gravity-14');
    final result = audit.Audit(level)..graph(50000);
    expect(result.limits['graph'], 'exhausted');
    expect(result.outcomes['invertedRide+changedWall'], {'11'});
    expect(result.masks, containsAll([0, 1, 2, 4]));
  });

  test('Classic brings back earlier pieces on winning routes', () async {
    final chapters = await loadCatalog(load);
    const minimum = [0, 5, 7, 8, 10, 10, 12, 12, 12, 12, 14, 14];
    final previous = <String>{};
    for (final (i, chapter) in chapters.indexed) {
      final file = i < 6 ? 'level' : chapter.id;
      final routes = jsonDecode(
        await load('test/fixtures/${file}_routes.json'),
      );
      final introduced = <String>{};
      var mixed = 0;
      for (final (slot, level) in chapter.levels.indexed) {
        final pieces = audit.features(level)..remove('flip');
        introduced.addAll(pieces);
        final returning = pieces.intersection(previous);
        if (i >= 12 && slot >= 5) {
          expect(returning, isNotEmpty, reason: level.id);
        }
        if (returning.isEmpty) continue;
        final paths = (routes[level.id] as List).cast<Json>();
        expect(
          paths.any((path) {
            final route = audit.replay(
              level,
              (path['taps'] as List).cast<int>(),
              path['beat'],
            );
            return (route['events'] as List).any(returning.contains);
          }),
          isTrue,
          reason: level.id,
        );
        mixed++;
      }
      expect(
        mixed,
        greaterThanOrEqualTo(i < minimum.length ? minimum[i] : 15),
        reason: chapter.id,
      );
      previous.addAll(introduced);
    }
  });

  test('clean Challenge handoffs build up to every finale board', () async {
    final chapters = await loadInsaneBook(load);
    final counts = <int>[];
    for (final chapter in chapters) {
      var required = 0;
      for (final level in chapter.levels) {
        final result = audit.Audit(level)..search(12000, clean: true);
        final outcomes = result.outcomes['flip+handoff']!;
        // A single bypass settles the question even for a cyclic layout.
        if (outcomes.any((code) => code.endsWith('0'))) continue;
        expect(result.limits['clean'], 'exhausted', reason: level.id);
        expect(outcomes, {'11'}, reason: level.id);
        required++;
        if (chapter == chapters.last) {
          expect(
            result.witnesses['fewest']!['taps'],
            hasLength(level.par),
            reason: level.id,
          );
        }
      }
      counts.add(required);
    }
    expect(counts, [0, 4, 7, 11, 15, 20]);
  });

  test('all Classic route rewards separate from par and one another', () async {
    for (final level in (await loadCatalog(
      load,
    )).expand((c) => c.levels).skip(3)) {
      final result = audit.Audit(level);
      final path = level.id.split('-').first;
      final file = switch (path) {
        'flip' ||
        'glass' ||
        'color' ||
        'traffic' ||
        'swivel' ||
        'trail' => 'level',
        'paper' => 'passage',
        _ => path,
      };
      final data =
          jsonDecode(await load('test/fixtures/${file}_routes.json'))[level.id]
              as List;
      for (final route in data) {
        final taps = (route['taps'] as List).cast<int>();
        final trace = audit.replay(level, taps, route['beat']);
        final normalized = audit.replay(
          level,
          trace['decisions'],
          route['beat'],
        );
        result.masks.add(normalized['stars']);
      }
      if ((result.report()['unseparated'] as List).isNotEmpty ||
          !result.masks.contains(0)) {
        result.graph(50000);
      }
      expect(result.report()['unseparated'], isEmpty, reason: level.id);
      expect(result.masks, contains(0), reason: level.id);
    }
  });

  test('Time has no idle obstacles or automatic gold rhythms', () async {
    for (final chapter in await loadTimedBook(load)) {
      for (final level in chapter.levels) {
        final result = audit.Audit(level)
          ..graph(50000)
          ..probe();
        expect(result.limits['graph'], 'exhausted', reason: level.id);
        expect(result.report()['untargeted'], isEmpty, reason: level.id);
        for (final policy in ['fixed', 'everyContact', 'periodic']) {
          expect(
            result.witnesses[policy]?['beat'] ?? 101,
            greaterThan(30),
            reason: '${level.id} $policy',
          );
        }
      }
    }
  });

  test('the pickup detour requires more than the clean tap', () async {
    final level = (await loadInsaneBook(load))
        .expand((c) => c.levels)
        .singleWhere((l) => l.id == 'insane-4-9');
    expect(drafts.hasShortcut(level), isFalse);
    for (final tap in [4, 5, 6]) {
      expect(audit.replay(level, [tap], 12)['stars'], 15);
    }
    for (final a in [18, 19, 20]) {
      for (final b in [23, 24, 25]) {
        expect(audit.replay(level, [a, b], 28)['stars'], 19);
      }
    }
  });
}
