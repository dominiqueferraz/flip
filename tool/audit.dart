import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/mechanics/clockwork.dart';
import 'package:beam_blips/mechanics/fault_lines.dart';
import 'package:beam_blips/mechanics/freight.dart';
import 'package:beam_blips/mechanics/furnace.dart';
import 'package:beam_blips/mechanics/masonry.dart';
import 'package:beam_blips/mechanics/switchboard.dart';
import 'package:beam_blips/rules.dart';
import 'package:beam_blips/route_goal.dart';

Iterable<int> contacts(Run before, Run after) sync* {
  final mirrors = before.level.mirrors;
  if (!before.level.insane) {
    if (mirrors.containsKey(after.position)) yield 0;
    return;
  }
  for (final (i, ball) in after.balls.indexed) {
    if (!before.balls[i].docked && mirrors.containsKey(ball.position)) yield i;
  }
}

// An encounter describes a specific observable event, not player intent.
Set<String> features(Level l) => {
  'flip',
  if (l.glass.isNotEmpty) 'glass',
  if (l.latches.isNotEmpty) 'latch',
  if (l.gates.isNotEmpty) 'gate',
  if (l.sweepers.isNotEmpty) 'sweeperLane',
  if (l.tunnels.isNotEmpty) 'tunnel',
  if (l.amber.isNotEmpty) ...['amber', 'amberReturn'],
  if (l.wraps) 'wrap',
  if (l.tailLength > 0) 'tail',
  if (l.bitTints.isNotEmpty) ...['tint', 'bar'],
  if (l.studio.beams.isNotEmpty) 'beam',
  if (l.studio.needles.isNotEmpty) 'besideNeedle',
  if (l.studio.passages.isNotEmpty) 'passage',
  if (l.studio.paper.isNotEmpty) 'paper',
  if (l.studio.rings.isNotEmpty) 'inversion',
  if (l.studio.shafts.isNotEmpty) ...[
    'shaft',
    if (l.studio.rings.isNotEmpty) 'invertedRide',
  ],
  if (l.studio.shields.isNotEmpty) 'spendShield',
  if (l.studio.stamps.isNotEmpty) 'fireStamp',
  if (l.mechanic.piece<Masonry>() != null) 'brick',
  if (l.mechanic.piece<FaultLines>() != null) 'seam',
  if (l.mechanic.piece<Freight>() != null) 'push',
  if (l.mechanic.piece<Switchboard>() != null) ...['switch', 'changedWall'],
  if (l.mechanic.piece<Clockwork>() != null) 'clock',
  if (l.mechanic.piece<Furnace>() != null) 'vent',
  if (l.insane) ...[
    'handoff',
    for (var i = 0; i < l.starts.length; i++) 'lead$i',
  ],
};

class Trace {
  final events = <String>{};
  final visits = <Cell, Set<(int, bool)>>{};
  final turns = <String>[];
  final decisions = <int>[];
  bool lastAngle = false;
  final amber = <Cell>{};

  void observe(Run r, Run n, bool tapped) {
    final l = r.level, p = n.position, s = l.studio, t = r.targetCell;
    if (tapped) events.add('flip');
    final due = contacts(r, n).toList();
    if (l.insane &&
        due.isNotEmpty &&
        lastAngle != n.flipped &&
        due.length == 1) {
      events.add('lead${due.single}');
    }
    if (due.isNotEmpty && lastAngle != n.flipped) decisions.add(r.beat);
    if (due.isNotEmpty) lastAngle = n.flipped;
    for (final i in due) {
      final cell = l.insane ? n.balls[i].position : p;
      turns.add('$i@${cell.x},${cell.y}:${n.flipped ? 1 : 0}');
      final history = visits[cell] ??= {};
      if (history.any((e) => e.$1 != i && e.$2 != n.flipped)) {
        events.add('handoff');
      }
      history.add((i, n.flipped));
    }
    void lane(Cell cell, bool bounced) {
      if (!bounced && l.gates.containsKey(cell)) events.add('gate');
      if (s.beams.any((b) => b.covers(cell))) events.add('beam');
      if (l.sweepers.any(
        (sw) =>
            cell.x >= min(sw.start.x, sw.end.x) &&
            cell.x <= max(sw.start.x, sw.end.x) &&
            cell.y >= min(sw.start.y, sw.end.y) &&
            cell.y <= max(sw.start.y, sw.end.y),
      )) {
        events.add('sweeperLane');
      }
    }

    if (l.insane) {
      for (final (i, ball) in n.balls.indexed) {
        if (!r.balls[i].docked) lane(ball.position, ball.bounced);
      }
      return;
    }
    lane(p, n.bounced);
    if (n.broken.length > r.broken.length) events.add('glass');
    if (n.charges != r.charges) events.add('latch');
    if (!n.bounced && l.tunnels.containsKey(t)) events.add('tunnel');
    if (l.amber.containsKey(p)) {
      events.add('amber');
      if (!amber.add(p)) events.add('amberReturn');
    }
    if (n.edgeCrossings > 0) events.add('wrap');
    if (n.body.isNotEmpty) events.add('tail');
    if (n.violet != r.violet) events.add('tint');
    if (!n.bounced && 'AB'.contains(l.rows[p.y][p.x])) events.add('bar');
    if (s.needles.any((c) => (c.x - p.x).abs() + (c.y - p.y).abs() == 1)) {
      events.add('besideNeedle');
    }
    if (!n.bounced && s.passages.containsKey(t)) events.add('passage');
    if (n.collapsed.isNotEmpty) events.add('paper');
    if (n.inverted != r.inverted) events.add('inversion');
    if (!n.bounced && s.shafts.contains(p)) {
      events.add('shaft');
      if (n.inverted) events.add('invertedRide');
    }
    final switchboard = r.mechanic.piece<Switchboard>();
    if (switchboard != null &&
        switchboard.switched &&
        switchboard.walls.containsKey(t)) {
      events.add('changedWall');
    }
    if (r.shielded && !n.shielded) events.add('spendShield');
    if (!n.bounced && s.stamps[p]?.fires(n.beat) == true) {
      events.add('fireStamp');
    }
    if (r.mechanic.piece<Masonry>()?.bricks.containsKey(t) == true) {
      events.add('brick');
    }
    if (r.mechanic.piece<FaultLines>()?.locations.containsKey(t) == true) {
      events.add('seam');
    }
    if (n.mechanic.piece<Freight>()?.pushBeat == n.beat) events.add('push');
    if (r.mechanic.piece<Switchboard>()?.switched !=
        n.mechanic.piece<Switchboard>()?.switched) {
      events.add('switch');
    }
    if (n.mechanic.mirrorAt(p, n.beat) != null) events.add('clock');
    if (n.mechanic.piece<Furnace>()?.vents.containsKey(p) == true) {
      events.add('vent');
    }
  }
}

int awards(Run run) =>
    run.starsAt(Duration(microseconds: (run.beat * 1000000 / 3).ceil()));

Json replay(Level l, List<int> taps, int beat) {
  var r = Run(l);
  final trace = Trace();
  while (!r.won && r.collision == null && r.beat < beat) {
    final tap = taps.contains(r.beat);
    if (tap) r.flip();
    final n = r.advance();
    trace.observe(r, n, tap);
    r = n;
  }
  if (!r.won || r.beat != beat || r.taps != taps.length) {
    throw StateError('Invalid replay ${l.id} $beat $taps');
  }
  return {
    'beat': beat,
    'taps': taps,
    'stars': awards(r),
    'decisions': trace.decisions,
    'bounces': r.bounces,
    'events': trace.events.toList()..sort(),
    'turns': trace.turns,
  };
}

class Audit {
  Audit(this.level);
  final Level level;
  final masks = <int>{};
  final paths = <String>{};
  final witnesses = <String, Json>{};
  final reached = <Cell>{};
  final outcomes = <String, Set<String>>{};
  final limits = <String, String>{};

  void win(Run r, List<int> taps, [String? policy]) {
    final route = replay(level, taps, r.beat);
    // Keep real inputs for policy replays. For star comparisons discard taps
    // that cancel before contact or happen after the final linked turn.
    final decisions = route['decisions'] as List<int>;
    if (decisions.length < taps.length) {
      if (policy != null) {
        final old = witnesses[policy];
        if (old == null || r.beat < old['beat']) witnesses[policy] = route;
      }
      var reduced = Run(level);
      while (reduced.beat < r.beat) {
        if (decisions.contains(reduced.beat)) reduced.flip();
        reduced = reduced.advance();
      }
      win(reduced, decisions);
      return;
    }
    final mask = awards(r);
    masks.add(mask);
    paths.add((route['turns'] as List).join('/'));
    final events = (route['events'] as List).cast<String>().toSet();
    void save(String key, {bool cheapest = false}) {
      final old = witnesses[key];
      if (old == null ||
          (cheapest
              ? taps.length < (old['taps'] as List).length
              : r.beat < old['beat'])) {
        witnesses[key] = route;
      }
    }

    save('fastest');
    save('fewest', cheapest: true);
    save('mask$mask');
    save('cheapestMask$mask', cheapest: true);
    if (level.hasBonusPickup && mask & 16 != 0) save('bonus', cheapest: true);
    if (level.insane && mask & 12 == 12 && !events.contains('handoff')) {
      save('cleanParNoHandoff');
    }
    if (level.timed && r.beat <= 30) save('gold', cheapest: true);
    if (policy != null) save(policy);
    if (r.taps == 0) save('noFlip');
    final premium = level.insane
        ? r.bounces == 0
        : level.timed
        ? r.beat <= 30
        : r.taps <= level.par;
    final items = features(level).toList();
    for (final (i, a) in items.indexed) {
      if (!events.contains(a)) {
        save('skip/$a');
        if (premium) save('premiumSkip/$a');
      }
      for (final b in items.skip(i + 1)) {
        final pair = '$a+$b';
        final code =
            '${events.contains(a) ? 1 : 0}${events.contains(b) ? 1 : 0}';
        (outcomes[pair] ??= {}).add(code);
        save('$pair/$code');
      }
    }
  }

  // Explore both angles at each contact. Keep histories distinct so that
  // timing, revisits, shared mirrors and earlier choices survive convergence.
  void search(int budget, {bool clean = false}) {
    assert(level.insane);
    final q = Queue<(Run, List<int>)>()..add((Run(level), const []));
    var expanded = 0;
    final horizon = clean ? 300 : 100;
    var cutoff = false;
    while (q.isNotEmpty && expanded < budget) {
      final (r, taps) = q.removeFirst();
      if (r.beat >= horizon) {
        cutoff = true;
        continue;
      }
      expanded++;
      final straight = r.advance();

      void visit(Run n, List<int> input) {
        if (n.collision != null || clean && n.bounces > 0) return;
        if (n.won) {
          win(n, input);
        } else {
          q.add((n, input));
        }
      }

      visit(straight, taps);
      if (contacts(r, straight).isNotEmpty) {
        r.flip();
        visit(r.advance(), [...taps, r.beat]);
      }
    }
    limits[clean ? 'clean' : 'all'] = q.isNotEmpty
        ? 'budget at beat ${q.first.$1.beat}'
        : cutoff
        ? 'horizon $horizon'
        : 'exhausted';
  }

  // Classic and Time have one ball. Merge only states with the same future
  // physics, award thresholds and encounter history. Shortest arrival wins.
  void graph(int budget) {
    final l = level;
    assert(!l.insane);
    final cycles = <int>[
      for (final g in l.gates.values) g.period,
      for (final s in l.sweepers) s.period,
      for (final c in [...l.studio.beams, ...l.studio.stamps.values]) c.period,
      for (final c
          in l.mechanic.piece<Clockwork>()?.clocks.values ?? <MirrorClock>[])
        2 * c.every,
      for (final v in l.mechanic.piece<Furnace>()?.vents.values ?? <Vent>[])
        v.period,
    ];
    final period = cycles.fold(1, (a, b) => a ~/ a.gcd(b) * b);
    final cap = max(l.routeLimit, l.starLimit) + 2;
    final seen = <String>{};
    final q = Queue<(Run, List<int>, Trace)>()
      ..add((Run(l), const [], Trace()));
    while (q.isNotEmpty && seen.length < budget) {
      final (r, taps, history) = q.removeFirst();
      final m = r.mechanic;
      final cargo = m.piece<Freight>();
      final key = [
        r.position,
        r.direction,
        r.flipped,
        r.violet,
        r.inverted,
        r.shielded,
        r.beat % period,
        if (l.timed) min(46, r.beat),
        min(r.taps, l.par + 1),
        min(r.bounces, cap),
        min(r.edgeCrossings, cap),
        r.usedTransfer,
        switch (l.routeGoal) {
          RouteGoal.latchPasses ||
          RouteGoal.linkedHits ||
          RouteGoal.bounceLimit ||
          RouteGoal.amberHits ||
          RouteGoal.seamHits ||
          RouteGoal.wallSwaps ||
          RouteGoal.clockHits ||
          RouteGoal.besideNeedle ||
          RouteGoal.inversions ||
          RouteGoal.glassBreak ||
          RouteGoal.delivery ||
          RouteGoal.cleanFloor ||
          RouteGoal.cleanShaft ||
          RouteGoal.cleanShield ||
          RouteGoal.cleanStamp ||
          RouteGoal.cleanStrikes => min(cap, r.routeProgress),
          _ => r.routeProgress,
        },
        r.collected,
        if (l.numbered.isNotEmpty) r.numberedTaken,
        r.broken,
        r.charges,
        r.turnedAmber,
        r.body,
        r.collapsed,
        r.usedShields,
        m.piece<Masonry>()?.bricks,
        m.piece<FaultLines>()?.cleared,
        m.piece<Switchboard>()?.switched,
        cargo?.crates,
        cargo?.removable,
        history.events,
        history.amber,
      ].join('|');
      if (!seen.add(key)) continue;
      reached.add(r.targetCell);
      final straight = r.advance();
      void visit(Run n, bool tap) {
        if (n.collision != null) return;
        final input = tap ? [...taps, r.beat] : taps;
        if (n.won) {
          win(n, input);
          return;
        }
        final trace = Trace()
          ..events.addAll(history.events)
          ..amber.addAll(history.amber)
          ..observe(r, n, tap);
        q.add((n, input, trace));
      }

      visit(straight, false);
      if (contacts(r, straight).isNotEmpty) {
        r.flip();
        visit(r.advance(), true);
      }
    }
    limits['graph'] = q.isEmpty ? 'exhausted' : 'budget';
  }

  void probe() {
    final rng = Random(42);
    final times = <int>[];
    void play(String policy, bool Function(Run, bool) choose) {
      var r = Run(level);
      final taps = <int>[];
      while (r.beat < 100 && r.collision == null && !r.won) {
        final n = r.advance();
        if (choose(r, contacts(r, n).isNotEmpty)) {
          taps.add(r.beat);
          r.flip();
          r = r.advance();
        } else {
          r = n;
        }
      }
      if (!r.won) return;
      if (policy == 'sample') times.add(r.beat);
      win(r, taps, policy);
    }

    play('fixed', (_, _) => false);
    if (level.insane) {
      for (var i = 0; i < level.starts.length; i++) {
        play(
          'follow$i',
          (r, hit) => hit && contacts(r, r.advance()).contains(i),
        );
      }
    }
    play('everyContact', (_, hit) => hit);
    for (var period = 1; period <= 12; period++) {
      for (var phase = 0; phase < period; phase++) {
        play('periodic', (r, _) => r.beat % period == phase);
      }
    }
    for (var i = 0; i < 200; i++) {
      play('sample', (_, hit) => hit && rng.nextBool());
    }
    times.sort();
    successes = times.length;
    if (successes >= 10) p05 = times[9];
  }

  int successes = 0;
  int? p05;

  Json report() {
    final slots = level.insane
        ? [4, 8, if (level.hasBonusPickup) 16]
        : [1, 2, 4];
    final hardware = <Cell>{
      ...level.studio.needles,
      ...level.glass,
      ...level.mirrors.keys,
      for (final (y, row) in level.rows.indexed)
        for (var x = 0; x < row.length; x++)
          if (row[x] == '#') Cell(x, y),
    };
    return {
      'id': level.id,
      'title': level.title,
      'limits': limits,
      'paths': paths.length,
      'sampleWins': successes,
      'p05Beat': p05,
      'masks': masks.toList()..sort(),
      'alwaysSeen': [
        for (final bit in slots)
          if (masks.isNotEmpty && masks.every((m) => m & bit != 0)) bit,
      ],
      'neverSeen': [
        for (final bit in slots)
          if (!masks.any((m) => m & bit != 0)) bit,
      ],
      'split': [
        for (final a in slots)
          for (final b in slots)
            if (a < b &&
                masks.any((m) => m & a != 0 && m & b == 0) &&
                masks.any((m) => m & b != 0 && m & a == 0))
              [a, b],
      ],
      'unseparated': [
        for (final a in slots)
          for (final b in slots)
            if (a < b && masks.every((m) => (m & a != 0) == (m & b != 0)))
              [a, b],
      ],
      if (!level.insane)
        'untargeted': [
          for (final p in hardware.difference(reached)) [p.x, p.y],
        ],
      'pairs': {
        for (final e in outcomes.entries) e.key: e.value.toList()..sort(),
      },
      'routes': witnesses,
    };
  }
}

void printReplay(Level level, Json route) {
  final taps = route['taps'] as List<int>;
  var r = Run(level);
  stdout.writeln('${level.title}  flips $taps  stars ${route["stars"]}');
  String at(Cell p) => '${String.fromCharCode(65 + p.x)}${p.y + 1}';
  while (!r.won) {
    final tap = taps.contains(r.beat);
    if (tap) r.flip();
    final n = r.advance();
    final positions = level.insane
        ? n.balls
              .map(
                (b) =>
                    '${at(b.position)}${b.docked
                        ? "*"
                        : b.bounced
                        ? "!"
                        : ""}',
              )
              .join(' ')
        : '${at(n.position)}${n.bounced ? "!" : ""}';
    stdout.writeln(
      '${r.beat.toString().padLeft(3)} ${tap ? "flip" : "hold angle"} -> $positions',
    );
    r = n;
  }
}

Future<void> main(List<String> args) async {
  final show = args.firstOrNull == '--replay';
  if (show && args.length != 3) throw ArgumentError('Use --replay BOARD ROUTE');
  Future<String> load(String path) => File(path).readAsString();
  final chapters = [
    ...await loadCatalog(load),
    ...await loadTimedBook(load),
    ...await loadInsaneBook(load),
  ];
  final fixtures = <String, dynamic>{};
  for (final file in Directory('test/fixtures').listSync().whereType<File>()) {
    if (file.path.endsWith('_routes.json')) {
      fixtures.addAll(jsonDecode(file.readAsStringSync()) as Json);
    }
  }
  var found = false;
  for (final chapter in chapters) {
    for (final (i, l) in chapter.levels.indexed) {
      if (show && l.id != args[1]) continue;
      if (args.isNotEmpty &&
          !args.contains(l.id) &&
          !args.contains(chapter.id)) {
        continue;
      }
      found = true;
      final a = Audit(l);
      final data = fixtures[l.id];
      for (final f
          in (data is List
                  ? data
                  : [
                      data,
                      if (data['pickupRoute'] != null) data['pickupRoute'],
                      if (data['bankRoute'] != null) data['bankRoute'],
                    ])
              .cast<Json>()) {
        final taps = (f['taps'] as List).cast<int>();
        var r = Run(l);
        while (r.beat < f['beat']) {
          if (taps.contains(r.beat)) r.flip();
          r = r.advance();
        }
        a.win(r, taps, 'fixture');
      }
      if (l.insane) a.search(12000, clean: true);
      final budget = int.parse(Platform.environment['AUDIT_STATES'] ?? '50000');
      if (l.insane) {
        a.search(budget);
      } else {
        a.graph(budget);
      }
      a.probe();
      if (show) {
        final route = a.witnesses[args.last];
        if (route == null) {
          throw ArgumentError(
            'Available routes ${a.witnesses.keys.join(", ")}',
          );
        }
        printReplay(l, route);
        return;
      }
      stdout.writeln(
        jsonEncode({
          'chapter': chapter.id,
          'slot': i + 1,
          'tutorial':
              l.tutorial != null ||
              l.zenTutorial != null ||
              !l.timed && i == 0 && chapter.guide.isNotEmpty,
          ...a.report(),
        }),
      );
    }
  }
  if (!found) throw ArgumentError('Unknown board or chapter $args');
}
