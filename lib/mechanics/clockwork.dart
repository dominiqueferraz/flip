import 'dart:math';

import '../chapter_mechanic.dart';

/// Each half-cycle holds one diagonal. The phase is measured in beats from
/// the start of the slash half-cycle, including the beat before launch.
class MirrorClock {
  const MirrorClock(this.every, this.phase);

  final int every, phase;

  bool backslash(int beat) => ((beat + phase) ~/ every).isOdd;
  int remaining(int beat) => every - (beat + phase) % every;
}

class Clockwork extends ChapterMechanic {
  Clockwork(Map<String, dynamic> data) {
    final schedules = data['clocks'] as Map<String, dynamic>;
    final rows = (data['rows'] as List).cast<String>();
    for (final (y, row) in rows.indexed) {
      for (var x = 0; x < row.length; x++) {
        final schedule = schedules[row[x]];
        if (schedule == null) continue;
        clocks[Point(x, y)] = MirrorClock(schedule['every'], schedule['phase']);
      }
    }
  }

  final clocks = <Point<int>, MirrorClock>{};

  @override
  Iterable<Point<int>> get pivots => clocks.keys;

  @override
  bool? mirrorAt(Point<int> cell, int beat) => clocks[cell]?.backslash(beat);

  @override
  Iterable<(Point<int>, String)> landmarks(int beat) sync* {
    for (final entry in clocks.entries) {
      final clock = entry.value;
      final direction = clock.backslash(beat) ? 'backslash' : 'slash';
      final remaining = clock.remaining(beat);
      yield (
        entry.key,
        'Clock mirror, $direction, turns in $remaining '
            '${remaining == 1 ? "beat" : "beats"}',
      );
    }
  }
}
