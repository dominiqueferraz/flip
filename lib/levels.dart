import 'dart:convert';
import 'dart:math';

import 'chapter_mechanic.dart';
import 'studio_tiles.dart';

typedef Cell = Point<int>;
typedef Json = Map<String, dynamic>;

List<Chapter> readChapters(String source) =>
    (jsonDecode(source) as List).cast<Json>().map(Chapter.new).toList();

class Chapter {
  Chapter(Json data, {ChapterMechanic Function(Json)? mechanic})
    : id = data['id'],
      name = data['name'],
      guide = data['verb'] ?? '',
      zenGuide = data['zenGuide'] ?? data['verb'] ?? '',
      background = data['bg'],
      levels = [
        for (final board in (data['levels'] as List).cast<Json>())
          Level(
            board,
            mechanic: mechanic?.call(board) ?? const ChapterMechanic(),
          ),
      ];

  final String id, name, guide, zenGuide;
  final int background;
  final List<Level> levels;
}

class Gate {
  Gate(Json data)
    : period = data['n'],
      duration = data['open'],
      phase = data['ph'];
  final int period, duration, phase;
  bool isOpen(int beat) => (beat + phase) % period < duration;
}

class Sweeper {
  Sweeper(Json data)
    : start = Cell(data['a'][0], data['a'][1]),
      end = Cell(data['b'][0], data['b'][1]),
      phase = data['ph'] ?? 0;
  final Cell start, end;
  final int phase;
  Point<double> at(double beat) {
    final length = max((end.x - start.x).abs(), (end.y - start.y).abs());
    final t = (beat + phase) % (2 * length);
    final f = min(t, 2 * length - t) / length;
    return Point(
      start.x + (end.x - start.x) * f,
      start.y + (end.y - start.y) * f,
    );
  }
}

class Level {
  Level(Json data, {this.mechanic = const ChapterMechanic()})
    : studio = StudioTiles(data),
      id = data['id'],
      tutorialId = data['tutorialId'],
      tutorial = data['tutorial'],
      zenTutorial = data['zenTutorial'] ?? data['tutorial'],
      title = data['title'],
      zenTitle = data['zenTitle'] ?? data['title'],
      zenGoal = data['zenGoal'] ?? data['goal'],
      goal = data['goal'],
      rows = (data['rows'] as List).cast<String>(),
      par = data['par'],
      optionalBits = data['optBits'] ?? false,
      needsBits = data['need'] == 'bits',
      wraps = data['wrap'] ?? false,
      tailLength = data['tail'] ?? 0,
      timeStarSeconds = data['timeStarSeconds'],
      sweepers = (data['sweep'] as List? ?? [])
          .cast<Json>()
          .map(Sweeper.new)
          .toList() {
    final mouths = <String, Cell>{};
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final p = Cell(x, y), tile = rows[y][x];
        switch (tile) {
          case '>':
          case '<':
          case 'v':
          case '^':
            start = p;
            direction = switch (tile) {
              '>' => const Cell(1, 0),
              '<' => const Cell(-1, 0),
              'v' => const Cell(0, 1),
              _ => const Cell(0, -1),
            };
          case 'E':
            exit = p;
          case 'g':
            glass.add(p);
          case 'I':
          case 'V':
            bitTints[p] = tile == 'V';
            bits.add(p);
          case 'o':
            bits.add(p);
          case '/':
          case r'\':
            mirrors[p] = tile == r'\';
          case 'p':
          case 'q':
            amber[p] = tile == 'q';
          case 'T':
          case 'U':
            final mate = mouths[tile];
            if (mate == null) {
              mouths[tile] = p;
            } else {
              tunnels[p] = mate;
              tunnels[mate] = p;
            }
          default:
            final passes = int.tryParse(tile);
            if (passes != null) latches[p] = passes;
        }
      }
    }
    for (final g in (data['gates'] as List? ?? []).cast<Json>()) {
      gates[Cell(g['x'], g['y'])] = Gate(g);
    }
  }

  final StudioTiles studio;
  final ChapterMechanic mechanic;
  final String? tutorialId, tutorial, zenTutorial;
  final String id, title, goal, zenTitle, zenGoal;
  final List<String> rows;
  final int par, tailLength;
  final int? timeStarSeconds;
  final bool optionalBits, needsBits, wraps;
  final List<Sweeper> sweepers;
  final gates = <Cell, Gate>{};
  final mirrors = <Cell, bool>{}, amber = <Cell, bool>{};
  final bitTints = <Cell, bool>{};
  final latches = <Cell, int>{};
  final glass = <Cell>{}, bits = <Cell>{};
  final tunnels = <Cell, Cell>{};
  Cell? exit;
  late final Cell start, direction;
  int get width => rows.first.length;
  int get height => rows.length;
  bool contains(Cell p) => p.x >= 0 && p.y >= 0 && p.x < width && p.y < height;
  List<String> get challenges => [
    'Finish',
    if (optionalBits)
      (bits.length == 1 ? 'Take the pickup' : 'All ${bits.length} pickups')
    else if (timeStarSeconds != null)
      'Finish in ${timeStarSeconds}s'
    else
      'No bounces',
    '$par ${par == 1 ? "tap" : "taps"} or fewer',
  ];
}
