import '../chapter_mechanic.dart';
import '../levels.dart';

class FaultLines extends ChapterMechanic {
  factory FaultLines(Json board) {
    final seams = [
      for (final seam in board['seams'] as List)
        [for (final cell in seam as List) Cell(cell[0], cell[1])],
    ];
    final locations = <Cell, (int, int)>{};
    for (final (s, seam) in seams.indexed) {
      for (final (i, cell) in seam.indexed) {
        locations[cell] = (s, i);
      }
    }
    return FaultLines._(seams, locations, List.filled(seams.length, 0));
  }

  FaultLines._(this.seams, this.locations, this.cleared);

  final List<List<Cell>> seams;
  final Map<Cell, (int, int)> locations;
  final List<int> cleared;

  @override
  bool get open => seams.indexed.every((e) => cleared[e.$1] == e.$2.length);

  @override
  bool blocks(Cell target, int arrivalBeat) {
    final location = locations[target];
    if (location == null) return false;
    final (s, index) = location;
    // An active front clears its next tile before the light enters that beat.
    return cleared[s] == 0 || index > cleared[s];
  }

  @override
  FaultLines advance(
    Cell from,
    Cell target,
    Cell direction,
    int arrivalBeat,
    bool bounced,
  ) {
    List<int>? updated;
    for (final (s, seam) in seams.indexed) {
      final count = cleared[s];
      if (count == seam.length || (count == 0 && target != seam.first)) {
        continue;
      }
      (updated ??= List.of(cleared))[s] = count + 1;
    }
    return updated == null ? this : FaultLines._(seams, locations, updated);
  }

  @override
  Iterable<(Cell, String)> landmarks(int beat) sync* {
    for (final (s, seam) in seams.indexed) {
      for (var i = cleared[s]; i < seam.length; i++) {
        yield (
          seam[i],
          i == 0
              ? 'Seam head, strike to start'
              : i == cleared[s]
              ? 'Seam, breaking next'
              : 'Intact seam',
        );
      }
    }
  }
}
