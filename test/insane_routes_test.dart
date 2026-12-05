import 'dart:convert';
import 'dart:io';

import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Replay every whole-beat combination in the allowed flip windows.
/// Beat zero is the first interval after launch.
Iterable<List<int>> timingChoices(List<List<int>> windows) sync* {
  if (windows.isEmpty) {
    yield [];
    return;
  }
  final first = windows.first;
  for (final tail in timingChoices(windows.sublist(1))) {
    for (var beat = first.first; beat <= first.last; beat++) {
      yield [beat, ...tail];
    }
  }
}

void main() {
  test('every Insane layout has a forgiving three-star route', () async {
    final chapters = await loadInsaneBook((path) => File(path).readAsString());
    final fixtures = jsonDecode(
      await File('test/fixtures/insane_routes.json').readAsString(),
    ) as Json;
    final layouts = <String>{};
    expect(chapters.length, 6);
    for (final (index, chapter) in chapters.indexed) {
      final count = index < 3 ? 2 : 3;
      expect(chapter.id, 'insane-${index + 1}');
      expect(chapter.levels.length, 20);
      for (final level in chapter.levels) {
        expect(level.insane, isTrue, reason: level.id);
        expect(layouts.add(level.rows.join('\n')), isTrue, reason: level.id);
        expect(Run(level).balls.length, count, reason: level.id);
        final route = fixtures.remove(level.id) as Json;
        final taps = (route['taps'] as List).cast<int>();
        final windows = [
          for (final pair in route['windows'] as List)
            (pair as List).cast<int>(),
        ];
        expect(windows, hasLength(taps.length), reason: level.id);
        for (final (i, window) in windows.indexed) {
          expect(
            window.last - window.first,
            greaterThanOrEqualTo(2),
            reason: level.id,
          );
          expect(taps[i], inInclusiveRange(window.first, window.last));
        }
        for (final schedule in timingChoices(windows)) {
          final reason = '${level.id} with flips on $schedule';
          var run = Run(level);
          for (var beat = 0; beat < route['beat']; beat++) {
            expect(run.won, isFalse, reason: reason);
            if (schedule.contains(beat)) run.flip();
            run = run.advance();
            expect(run.collision, isNull, reason: reason);
          }
          expect(run.won, isTrue, reason: reason);
          expect(
            run.balls.every((ball) => ball.docked),
            isTrue,
            reason: reason,
          );
          expect(run.bounces, 0, reason: reason);
          expect(run.starsAt(Duration.zero), 7, reason: reason);
        }
      }
    }
    expect(fixtures, isEmpty);
  });
}
