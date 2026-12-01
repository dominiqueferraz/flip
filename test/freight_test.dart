import 'package:beam_blips/levels.dart';
import 'package:beam_blips/mechanics/freight.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a push rebounds and opens the well as the last crate parks', () {
    final data = <String, dynamic>{
      'id': 'freight-test',
      'title': 'Dock',
      'goal': 'Park the crate.',
      'rows': ['>CSE'],
      'par': 0,
    };
    final start = Run(Level(data, mechanic: Freight(data)));
    final next = start.advance();
    expect(start.open, isFalse);
    expect(next.bounced, isTrue);
    expect(next.position, start.position);
    expect(next.direction, const Cell(-1, 0));
    expect(next.open, isTrue);
    expect(next.won, isFalse);
    expect((start.mechanic as Freight).crates, {const Cell(1, 0)});
  });

  test('a parked block can move again and another block can stop it', () {
    final state = Freight({
      'rows': ['>.*C.S'],
    });
    const west = Cell(-1, 0), east = Cell(1, 0);
    final jam = state.advance(
      const Cell(1, 0),
      const Cell(2, 0),
      east,
      1,
      true,
    );
    expect(jam, same(state));
    final moved = state.advance(
      const Cell(3, 0),
      const Cell(2, 0),
      west,
      2,
      true,
    );
    expect(moved.crates, {const Cell(1, 0), const Cell(3, 0)});
    expect(moved.landmarks(2), contains((const Cell(2, 0), 'Empty socket')));
  });

  test('clearing a pane makes room to push a crate through its cell', () {
    final state = Freight({
      'rows': ['>CgS'],
    });
    const east = Cell(1, 0), west = Cell(-1, 0);
    final jam = state.advance(
      const Cell(0, 0),
      const Cell(1, 0),
      east,
      1,
      true,
    );
    expect(jam, same(state));
    final clear = state.advance(
      const Cell(3, 0),
      const Cell(2, 0),
      west,
      2,
      true,
    );
    final moved = clear.advance(
      const Cell(0, 0),
      const Cell(1, 0),
      east,
      3,
      true,
    );
    expect(moved.crates, {const Cell(2, 0)});
  });
}
