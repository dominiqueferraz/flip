import '../chapter_mechanic.dart';
import '../levels.dart';

class Switchboard extends ChapterMechanic {
  factory Switchboard(Json board) {
    final rows = (board['rows'] as List).cast<String>();
    final switches = <Cell>{};
    final walls = <Cell, bool>{};
    for (final (y, row) in rows.indexed) {
      for (var x = 0; x < row.length; x++) {
        switch (row[x]) {
          case '!':
            switches.add(Cell(x, y));
          case 'X':
            walls[Cell(x, y)] = false;
          case 'Y':
            walls[Cell(x, y)] = true;
        }
      }
    }
    return Switchboard._(switches, walls, false);
  }

  Switchboard._(this.switches, this.walls, this.switched);
  final Set<Cell> switches;
  final Map<Cell, bool> walls;
  final bool switched;

  @override
  bool blocks(Cell target, int arrivalBeat) => walls[target] == switched;

  @override
  Switchboard advance(
    Cell from,
    Cell target,
    Cell direction,
    int arrivalBeat,
    bool bounced,
  ) => bounced ? this : enterOutlet(target);

  @override
  Switchboard enterOutlet(Cell cell) => switches.contains(cell)
      ? Switchboard._(switches, walls, !switched)
      : this;

  @override
  Iterable<(Cell, String)> landmarks(int beat) sync* {
    for (final cell in switches) {
      yield (cell, 'Floor switch, swaps both wall sets');
    }
    for (final entry in walls.entries) {
      final name = entry.value ? 'Double-stripe wall' : 'Single-stripe wall';
      yield (entry.key, '$name, ${entry.value == switched ? "solid" : "open"}');
    }
  }
}
