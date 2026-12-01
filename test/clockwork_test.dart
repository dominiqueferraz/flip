import 'package:beam_blips/levels.dart';
import 'package:beam_blips/mechanics/clockwork.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a clock turns before reflection and ignores a simultaneous tap', () {
    final data = {
      'id': 'clock-boundary',
      'title': 'Clock boundary',
      'goal': 'Reach the well.',
      'rows': ['.v.', '.cE'],
      'clocks': {
        'c': {'every': 2, 'phase': 1},
      },
      'par': 0,
    };
    final clock = Clockwork(data);
    final level = Level(data, mechanic: clock);
    const pivot = Cell(1, 1);
    expect(clock.mirrorAt(pivot, 0), false);
    expect(clock.clocks[pivot]!.remaining(0), 1);
    for (final run in [Run(level), Run(level)..flip()]) {
      final arrival = run.advance();
      expect(arrival.position, pivot);
      expect(clock.mirrorAt(pivot, arrival.beat), true);
      expect(clock.clocks[pivot]!.remaining(arrival.beat), 2);
      expect(arrival.direction, const Cell(1, 0));
      expect(arrival.advance().won, isTrue);
    }
  });
}
