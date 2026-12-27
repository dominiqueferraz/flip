import 'dart:convert';
import 'dart:math';

import 'chapter_mechanic.dart';
import 'route_goal.dart';
import 'studio_tiles.dart';

typedef Cell = Point<int>;
typedef Json = Map<String, dynamic>;

const timedDoublePaceLimit = Duration(seconds: 5);

List<Chapter> readChapters(String source) =>
    (jsonDecode(source) as List).cast<Json>().map(Chapter.new).toList();

class Chapter {
  Chapter(
    Json data, {
    ChapterMechanic Function(Json)? mechanic,
    bool timed = false,
  }) : id = data['id'],
       name = data['name'],
       zenName = data['zenName'],
       guide = data['verb'] ?? '',
       zenGuide = data['zenGuide'] ?? data['verb'] ?? '',
       background = data['bg'],
       levels = [
         for (final board in (data['levels'] as List).cast<Json>())
           Level(
             board,
             timed: timed,
             mechanic: mechanic?.call(board) ?? const ChapterMechanic(),
           ),
       ];

  final String id, name, guide, zenGuide;
  final String? zenName;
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
  int get length => max((end.x - start.x).abs(), (end.y - start.y).abs());
  int get period => 2 * length;
  Point<double> at(double beat) {
    final t = (beat + phase) % period;
    final f = min(t, 2 * length - t) / length;
    return Point(
      start.x + (end.x - start.x) * f,
      start.y + (end.y - start.y) * f,
    );
  }
}

enum RouteChallenge {
  pickups,
  bounces,
  edgeCrossings,
  skipShortcut,
  pickupsAndBounces,
  splitTints,
}

class Level {
  Level(
    Json data, {
    this.timed = false,
    this.mechanic = const ChapterMechanic(),
  }) : insane = data['insane'] == true,
       studio = StudioTiles(data),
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
       routeGoal = data['routeGoal'] == null
           ? null
           : RouteGoal.values.byName(data['routeGoal']),
       starLimit = data['starLimit'] ?? 0,
       pickupSide = data['pickupSide'],
       routeChallenge = switch (data) {
         {'splitTints': true} => RouteChallenge.splitTints,
         {'optBits': true, 'bounceLimit': int _} =>
           RouteChallenge.pickupsAndBounces,
         {'optBits': true} => RouteChallenge.pickups,
         {'avoidTransfers': true} => RouteChallenge.skipShortcut,
         {'wrapLimit': int _} => RouteChallenge.edgeCrossings,
         _ => RouteChallenge.bounces,
       },
       routeLimit = data['wrapLimit'] ?? data['bounceLimit'] ?? 0,
       numberedTints = [
         for (final tint in data['numberedTints'] ?? const [])
           switch (tint) {
             'violet' => true,
             'ivory' => false,
             _ => throw FormatException('Invalid numbered tint: $tint'),
           },
       ],
       needsBits = data['need'] == 'bits',
       wraps = data['wrap'] ?? false,
       tailLength = data['tail'] ?? 0,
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
            final heading = switch (tile) {
              '>' => const Cell(1, 0),
              '<' => const Cell(-1, 0),
              'v' => const Cell(0, 1),
              _ => const Cell(0, -1),
            };
            starts.add((position: p, direction: heading));
          case 'E':
            exits.add(p);
          case 'g':
            glass.add(p);
          case 'I':
          case 'V':
            bitTints[p] = tile == 'V';
            bits.add(p);
          case '①':
          case '②':
          case '③':
            numbered[p] = tile.codeUnitAt(0) - '①'.codeUnitAt(0) + 1;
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
    if (numberedTints.isNotEmpty &&
        numberedTints.length != numbered.values.toSet().length) {
      throw FormatException('Each numbered group needs one tint on $id.');
    }
    if (numbered.isNotEmpty) {
      final groups = numbered.values.toSet();
      if (timed || insane || groups.length != groups.reduce(max)) {
        throw FormatException(
          'Expected consecutive Classic pickup groups on $id.',
        );
      }
    }
    if (insane && (starts.length < 2 || starts.length > 3 || exits.isEmpty)) {
      throw FormatException(
        'Challenge level $id needs two or three docks and at least one exit.',
      );
    }
  }

  final bool timed, insane;
  final StudioTiles studio;
  final ChapterMechanic mechanic;
  final String? tutorialId, tutorial, zenTutorial;
  final String id, title, goal, zenTitle, zenGoal;
  final List<String> rows;
  final int par, tailLength;
  final RouteChallenge routeChallenge;
  final RouteGoal? routeGoal;
  final int starLimit;
  final String? pickupSide;
  final int routeLimit;
  final bool needsBits, wraps;
  final List<Sweeper> sweepers;
  final gates = <Cell, Gate>{};
  final mirrors = <Cell, bool>{}, amber = <Cell, bool>{};
  final bitTints = <Cell, bool>{};
  final List<bool> numberedTints;
  bool? groupTint(int group) =>
      numberedTints.isEmpty ? null : numberedTints[group - 1];
  final numbered = <Cell, int>{};
  final latches = <Cell, int>{};
  final glass = <Cell>{}, bits = <Cell>{};
  final tunnels = <Cell, Cell>{};
  final starts = <({Cell position, Cell direction})>[];
  final exits = <Cell>{};
  Cell? get exit => exits.lastOrNull;
  Cell get start => starts.first.position;
  Cell get direction => starts.first.direction;
  int get width => rows.first.length;
  int get height => rows.length;
  bool contains(Cell p) => p.x >= 0 && p.y >= 0 && p.x < width && p.y < height;
  bool get hasBonusPickup => insane && !needsBits && bits.isNotEmpty;
  int get starCount => hasBonusPickup ? 5 : (timed || insane ? 4 : 3);
  bool get canFinishWithoutStars =>
      timed ||
      routeGoal != null ||
      routeChallenge == RouteChallenge.pickupsAndBounces ||
      routeChallenge == RouteChallenge.splitTints;
  String _tintTarget(bool violet) {
    final count = bitTints.values.where((tint) => tint == violet).length;
    final shape = violet ? 'violet diamond' : 'ivory dot';
    final qualifier = numberedTints.isEmpty ? '' : 'unnumbered ';
    return '$count $qualifier$shape${count == 1 ? "" : "s"}';
  }

  String get _pickupTarget {
    if (numbered.isNotEmpty) {
      return bits.length == 1
          ? 'Take the unnumbered pickup'
          : 'All ${bits.length} unnumbered pickups';
    }
    if (bitTints.isNotEmpty &&
        bitTints.length == bits.length &&
        bitTints.values.every((tint) => tint == bitTints.values.first)) {
      return _tintTarget(bitTints.values.first);
    }
    return bits.length == 1 ? 'Take the pickup' : 'All ${bits.length} pickups';
  }

  String get _bounceTarget => routeLimit == 0
      ? 'No bounces'
      : 'At most $routeLimit ${routeLimit == 1 ? "bounce" : "bounces"}';
  String get parTarget => '$par ${par == 1 ? "tap" : "taps"} or fewer';

  List<String> get challenges => challengesFor(ink: true);

  List<String> challengesFor({required bool ink}) => insane
      ? [
          'Finish',
          'No slowdown',
          'No rebounds',
          parTarget,
          if (hasBonusPickup) 'Bonus pickup',
        ]
      : timed
      ? [
          '15s or less',
          '12s or less',
          '10s or less',
          '${timedDoublePaceLimit.inSeconds}s or less at 2×',
        ]
      : [
          switch (routeChallenge) {
            RouteChallenge.pickupsAndBounces => _bounceTarget,
            RouteChallenge.splitTints => _tintTarget(false),
            _ => routeGoal?.label(this, ink: ink) ?? 'Finish',
          },
          switch (routeChallenge) {
            RouteChallenge.splitTints => _tintTarget(true),
            RouteChallenge.pickups ||
            RouteChallenge.pickupsAndBounces => _pickupTarget,
            RouteChallenge.skipShortcut =>
              tunnels.isEmpty ? 'Bypass the inlet' : 'Skip the tunnel',
            RouteChallenge.edgeCrossings when routeLimit == 0 =>
              'No edge crossings',
            RouteChallenge.edgeCrossings =>
              'At most $routeLimit edge ${routeLimit == 1 ? "crossing" : "crossings"}',
            RouteChallenge.bounces => _bounceTarget,
          },
          parTarget,
        ];
}
