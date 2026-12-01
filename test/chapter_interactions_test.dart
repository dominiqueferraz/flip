import 'package:beam_blips/levels.dart';
import 'package:beam_blips/mechanics/fault_lines.dart';
import 'package:beam_blips/mechanics/furnace.dart';
import 'package:beam_blips/mechanics/switchboard.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'a seam opens one tile per beat and the wave continues away from the head',
    () {
      final data = {
        'seams': [
          [
            [1, 0],
            [2, 0],
            [3, 0],
          ],
        ],
      };
      final initial = FaultLines(data);
      const from = Cell(0, 0), right = Cell(1, 0);
      final untouched = initial.advance(from, const Cell(2, 0), right, 1, true);
      expect(untouched, same(initial));
      final started = initial.advance(from, right, right, 1, true);
      expect(initial.blocks(right, 1), isTrue);
      expect(started.blocks(const Cell(2, 0), 2), isFalse);
      expect(started.blocks(const Cell(3, 0), 2), isTrue);
      final advancing = started.advance(from, from, right, 2, false);
      expect(advancing.open, isFalse);
      expect(advancing.advance(from, from, right, 3, false).open, isTrue);
    },
  );

  test('a floor switch swaps wall solidity on entry only', () {
    final initial = Switchboard({
      'rows': ['v!XY'],
    });
    const from = Cell(0, 0), plate = Cell(1, 0), a = Cell(2, 0), b = Cell(3, 0);
    expect(initial.blocks(a, 1), isTrue);
    expect(initial.blocks(b, 1), isFalse);
    final swapped = initial.advance(from, plate, plate, 1, false);
    expect(swapped.blocks(a, 2), isFalse);
    expect(swapped.blocks(b, 2), isTrue);
    expect(swapped.advance(plate, b, plate, 2, true), same(swapped));
  });

  test(
    'a vent warns before firing and checks the cell occupied on arrival',
    () {
      final data = {
        'id': 'furnace-test',
        'title': 'Vent',
        'goal': 'Reach the well.',
        'par': 0,
        'rows': ['>..E'],
        'vents': [
          {'x': 1, 'y': 0, 'period': 4, 'phase': 3},
        ],
      };
      final furnace = Furnace(data);
      final vent = furnace.vents[const Cell(1, 0)]!;
      expect(vent.warns(0), isTrue);
      final run = Run(Level(data, mechanic: furnace)).advance();
      expect(run.collision, Collision.furnace);
      expect(run.won, isFalse);
    },
  );
}
