import 'levels.dart';

/// Live beats start at the phase offset and repeat from the pre-launch beat 0.
class BeatCycle {
  BeatCycle(Json data)
    : period = data['period'],
      phase = data['phase'] ?? 0,
      hot = data['hot'] ?? 1 {
    if (period < 1 || hot < 1 || hot > period) {
      throw FormatException('Invalid beat cycle: $data');
    }
  }
  final int period, phase, hot;

  bool fires(int beat) => (beat + phase) % period < hot;
  bool warns(int beat) => !fires(beat) && fires(beat + 1);
}

Cell _cell(dynamic point) => Cell(point[0] as int, point[1] as int);

class PulseBeam extends BeatCycle {
  PulseBeam(Json data)
    : a = _cell(data['a']),
      b = _cell(data['b']),
      super(data) {
    if (a.x != b.x && a.y != b.y) {
      throw FormatException('A beam needs a straight lane: $data');
    }
  }

  final Cell a, b;

  bool covers(Cell p) =>
      (a.x - p.x) * (b.x - p.x) <= 0 && (a.y - p.y) * (b.y - p.y) <= 0;

  Iterable<Cell> get cells sync* {
    final step = Cell((b.x - a.x).sign, (b.y - a.y).sign);
    for (var p = a; ; p += step) {
      yield p;
      if (p == b) return;
    }
  }
}

class TimedStamp extends BeatCycle {
  TimedStamp(super.data)
    : direction = switch (data['dir']) {
        'N' => const Cell(0, -1),
        'S' => const Cell(0, 1),
        'E' => const Cell(1, 0),
        'W' => const Cell(-1, 0),
        _ => throw FormatException('Unknown stamp heading: $data'),
      };
  final Cell direction;
}

/// Coordinates are independent of the chapter so familiar pieces can return.
class StudioTiles {
  StudioTiles(Json data)
    : needles = _cells(data, 'needles'),
      rings = _cells(data, 'rings'),
      shafts = _cells(data, 'shafts'),
      paper = _cells(data, 'paper'),
      shields = _cells(data, 'shields'),
      beams = [for (final b in _entries(data, 'beams')) PulseBeam(b)],
      passages = {
        for (final p in _entries(data, 'passages'))
          _cell(p['in']): _cell(p['out']),
      },
      stamps = {
        for (final s in _entries(data, 'stamps'))
          Cell(s['x'], s['y']): TimedStamp(s),
      };

  final Set<Cell> needles, rings, shafts, paper, shields;
  final List<PulseBeam> beams;
  final Map<Cell, Cell> passages;
  final Map<Cell, TimedStamp> stamps;

  static Set<Cell> _cells(Json data, String key) => {
    for (final p in data[key] as List? ?? const []) _cell(p),
  };
  static Iterable<Json> _entries(Json data, String key) =>
      (data[key] as List? ?? const []).cast<Json>();

  Iterable<String> get chapterIds sync* {
    if (needles.isNotEmpty) yield 'needles';
    if (beams.isNotEmpty) yield 'pulse';
    if (passages.isNotEmpty || paper.isNotEmpty) yield 'passage';
    if (rings.isNotEmpty || shafts.isNotEmpty) yield 'gravity';
    if (shields.isNotEmpty) yield 'shield';
    if (stamps.isNotEmpty) yield 'stamp';
  }

  Iterable<Cell> get fixtures sync* {
    for (final beam in beams) {
      yield beam.a;
      yield beam.b;
    }
    yield* needles;
    yield* rings;
    yield* shafts;
    yield* paper;
    yield* shields;
    yield* passages.keys;
    yield* passages.values;
    yield* stamps.keys;
  }
}
