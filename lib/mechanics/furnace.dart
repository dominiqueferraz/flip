import '../chapter_mechanic.dart';
import '../levels.dart';

class Vent {
  Vent(Json data)
    : period = data['period'],
      phase = data['phase'] ?? 0,
      hot = data['hot'] ?? 1;
  final int period, phase, hot;
  bool fires(int beat) => (beat + phase) % period < hot;
  bool warns(int beat) => !fires(beat) && fires(beat + 1);
}

class Furnace extends ChapterMechanic {
  Furnace(Json board)
    : vents = {
        for (final vent in (board['vents'] as List).cast<Json>())
          Cell(vent['x'], vent['y']): Vent(vent),
      };
  final Map<Cell, Vent> vents;

  @override
  bool lethal(Cell cell, int beat) => vents[cell]?.fires(beat) == true;

  @override
  Iterable<(Cell, String)> landmarks(int beat) sync* {
    for (final entry in vents.entries) {
      final vent = entry.value;
      yield (
        entry.key,
        'Vent, ${vent.fires(beat)
            ? "firing"
            : vent.warns(beat)
            ? "fires next beat"
            : "cool"}',
      );
    }
  }
}
