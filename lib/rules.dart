import 'dart:math';

import 'chapter_mechanic.dart';
import 'levels.dart';

const finishStar = 1;
const timedPaceStar = 1 << 3;
const timedTierMask = timedPaceStar - 1;

enum Collision { trail, sweeper, furnace, puncture, beam, gap }

class BallState {
  const BallState(
    this.position,
    this.direction, {
    this.bounced = false,
    this.docked = false,
  });

  final Cell position, direction;
  final bool bounced, docked;
}

class Run {
  Run(this.level)
    : mechanic = level.mechanic,
      position = level.start,
      direction = level.direction,
      balls = level.insane
          ? [
              for (final start in level.starts)
                BallState(start.position, start.direction),
            ]
          : const [];

  Run._next(Run previous)
    : level = previous.level,
      mechanic = previous.mechanic,
      position = previous.position,
      direction = previous.direction,
      beat = previous.beat + 1,
      flipped = previous.flipped,
      violet = previous.violet,
      taps = previous.taps,
      usedSlowdown = previous.usedSlowdown,
      balls = previous.balls,
      bounces = previous.bounces,
      routeProgress = previous.routeProgress,
      edgeCrossings = previous.edgeCrossings,
      usedTransfer = previous.usedTransfer,
      numberedTaken = previous.numberedTaken,
      collected = previous.collected,
      broken = previous.broken,
      charges = previous.charges,
      turnedAmber = previous.turnedAmber,
      body = previous.body,
      inverted = previous.inverted,
      shielded = previous.shielded,
      collapsed = previous.collapsed,
      usedShields = previous.usedShields;

  final Level level;
  ChapterMechanic mechanic;
  Cell position, direction;
  List<BallState> balls;
  int beat = 0, taps = 0, bounces = 0;
  int edgeCrossings = 0;
  int routeProgress = 0;
  bool usedTransfer = false;
  bool usedSlowdown = false;
  bool flipped = false, violet = false, bounced = false;
  Set<Cell> collected = {}, broken = {}, turnedAmber = {};
  Map<Cell, int> charges = {};
  List<Cell> body = [];
  bool inverted = false, shielded = false;
  Set<Cell> collapsed = {}, usedShields = {};
  Collision? collision;
  ({Point<num> point, double fraction})? contact;

  bool hasHitAt(double fraction) =>
      contact != null && fraction >= contact!.fraction;

  void flip() {
    flipped = !flipped;
    taps++;
  }

  void markSlowdownUsed() => usedSlowdown = true;

  Set<Cell> numberedTaken = {};

  int get pickupCount => collected.length + numberedTaken.length;

  int? get activeGroup {
    int? group;
    for (final entry in level.numbered.entries) {
      if (!numberedTaken.contains(entry.key) &&
          (group == null || entry.value < group)) {
        group = entry.value;
      }
    }
    return group;
  }

  bool get open =>
      numberedTaken.length == level.numbered.length &&
      mechanic.open &&
      broken.length == level.glass.length &&
      (!level.needsBits || collected.length == level.bits.length) &&
      level.latches.entries.every((e) => charges[e.key] == e.value);
  bool get won =>
      beat > 0 &&
      collision == null &&
      open &&
      (level.insane
          ? balls.every((ball) => ball.docked)
          : level.exit == null || position == level.exit);

  int starsAt(Duration activeTime, {bool doublePace = false}) {
    if (!won) return 0;
    if (level.insane) {
      return finishStar |
          (usedSlowdown ? 0 : 2) |
          (bounces == 0 ? 4 : 0) |
          (taps <= level.par ? 8 : 0) |
          (level.hasBonusPickup && collected.containsAll(level.bits) ? 16 : 0);
    }
    if (level.timed) {
      if (doublePace) {
        return activeTime <= timedDoublePaceLimit ? timedPaceStar : 0;
      }
      if (activeTime <= const Duration(seconds: 10)) return timedTierMask;
      if (activeTime <= const Duration(seconds: 12)) return 3;
      if (activeTime <= const Duration(seconds: 15)) return 1;
      return 0;
    }
    final routeStar = level.routeGoal?.earned(this) ?? true;
    final (first, second) = switch (level.routeChallenge) {
      RouteChallenge.pickups => (
        routeStar,
        collected.length == level.bits.length,
      ),
      RouteChallenge.bounces => (routeStar, bounces <= level.routeLimit),
      RouteChallenge.edgeCrossings => (
        routeStar,
        edgeCrossings <= level.routeLimit,
      ),
      RouteChallenge.skipShortcut => (routeStar, !usedTransfer),
      RouteChallenge.pickupsAndBounces => (
        bounces <= level.routeLimit,
        collected.length == level.bits.length,
      ),
      RouteChallenge.splitTints => (
        _collectedTint(false),
        _collectedTint(true),
      ),
    };
    return (first ? 1 : 0) | (second ? 2 : 0) | (taps <= level.par ? 4 : 0);
  }

  bool _collectedTint(bool violet) => level.bitTints.entries.every(
    (bit) => bit.value != violet || collected.contains(bit.key),
  );

  void _reflect() {
    final mirror = level.mirrors[position], spring = level.amber[position];
    final automatic = mechanic.mirrorAt(position, beat);
    if (mirror == null && spring == null && automatic == null) return;
    final backslash =
        automatic ??
        (mirror != null
            ? mirror != flipped
            : spring! != turnedAmber.contains(position));
    direction = _reflectedDirection(direction, backslash);
    if (spring != null) {
      turnedAmber = {...turnedAmber};
      if (!turnedAmber.remove(position)) turnedAmber.add(position);
    }
  }

  static Cell _reflectedDirection(Cell incoming, bool backslash) =>
      backslash ? Cell(incoming.y, incoming.x) : Cell(-incoming.y, -incoming.x);

  Cell get targetCell {
    final target = position + direction;
    return level.wraps
        ? Cell(target.x % level.width, target.y % level.height)
        : target;
  }

  bool transfersTo(Run next) =>
      !next.bounced &&
      (level.studio.passages[targetCell] ?? level.tunnels[targetCell]) ==
          next.position;

  void _hit(Collision cause, Cell cell) {
    collision = cause;
    contact = (point: cell, fraction: 1);
  }

  void _collect(Cell cell) {
    final tile = level.rows[cell.y][cell.x];
    if (tile == 'a' || tile == 'b') violet = tile == 'b';
    final count = charges[cell] ?? 0;
    if (count < (level.latches[cell] ?? 0)) {
      charges = {...charges, cell: count + 1};
    }
    final group = level.numbered[cell];
    if (group != null) {
      final requiredTint = level.groupTint(group);
      if (!numberedTaken.contains(cell) &&
          group == activeGroup &&
          (requiredTint == null || requiredTint == violet)) {
        numberedTaken = {...numberedTaken, cell};
        mechanic = mechanic.collectNumber(cell);
      }
      return;
    }
    final tint = level.bitTints[cell];
    if (level.bits.contains(cell) &&
        !collected.contains(cell) &&
        (tint == null || tint == violet)) {
      collected = {...collected, cell};
    }
  }

  void _enterStudio(Cell cell) {
    final tiles = level.studio;
    if (collapsed.contains(cell)) {
      _hit(Collision.gap, cell);
      return;
    }
    if (tiles.needles.contains(cell)) {
      if (!shielded) {
        _hit(Collision.puncture, cell);
        return;
      }
      shielded = false;
    }
    if (!shielded &&
        tiles.shields.contains(cell) &&
        !usedShields.contains(cell)) {
      shielded = true;
      usedShields = {...usedShields, cell};
    }
    if (tiles.rings.contains(cell)) inverted = !inverted;
    if (tiles.shafts.contains(cell)) direction = Cell(0, inverted ? -1 : 1);
    final stamp = tiles.stamps[cell];
    if (stamp != null && stamp.fires(beat)) direction = stamp.direction;
  }

  Iterable<(Cell, String)> get studioLandmarks sync* {
    final tiles = level.studio;
    for (final cell in tiles.needles) {
      yield (cell, 'Puncture hazard');
    }
    for (final beam in tiles.beams) {
      final state = beam.fires(beat)
          ? 'live'
          : beam.warns(beat)
          ? 'live next beat'
          : 'safe';
      for (final cell in beam.cells) {
        yield (cell, 'Pulsed beam, $state');
      }
    }
    for (final passage in tiles.passages.entries) {
      yield (passage.key, 'One-way passage inlet');
      yield (passage.value, 'One-way passage outlet');
    }
    for (final cell in tiles.rings) {
      yield (cell, 'Inversion ring, reverses every shaft');
    }
    for (final cell in tiles.shafts) {
      yield (cell, inverted ? 'Shaft pointing up' : 'Shaft pointing down');
    }
    for (final cell in tiles.paper) {
      yield (
        cell,
        collapsed.contains(cell) ? 'Collapsed gap' : 'Single-use floor',
      );
    }
    for (final cell in tiles.shields) {
      if (!usedShields.contains(cell)) yield (cell, 'Shield pickup');
    }
    for (final e in tiles.stamps.entries) {
      final direction = switch ((e.value.direction.x, e.value.direction.y)) {
        (1, 0) => 'right',
        (-1, 0) => 'left',
        (0, 1) => 'down',
        _ => 'up',
      };
      yield (
        e.key,
        e.value.fires(beat + 1)
            ? 'Timed turn, $direction on next arrival'
            : 'Timed turn, quiet on next arrival',
      );
    }
  }

  Run advance() {
    if (level.insane) return _advanceBalls();
    final next = Run._next(this);
    final target = targetCell;
    final tile = level.contains(target) ? level.rows[target.y][target.x] : '#';
    final glassHit = tile == 'g' && !broken.contains(target);
    next.bounced =
        glassHit ||
        mechanic.blocks(target, next.beat) ||
        tile == '#' ||
        (tile == 'A' && violet) ||
        (tile == 'B' && !violet) ||
        level.gates[target]?.isOpen(next.beat) == false;
    next.mechanic = mechanic.advance(
      position,
      target,
      direction,
      next.beat,
      next.bounced,
    );
    final passage = level.studio.passages[target];
    final tunnel = passage ?? level.tunnels[target];
    if (next.bounced) {
      if (glassHit) {
        next.broken = {...broken, target};
      } else {
        next.bounces++;
      }
      next.direction = Cell(-direction.x, -direction.y);
      next._reflect();
    } else {
      if (level.tailLength > 0) {
        next.body = [
          position,
          ...body,
        ].take(collected.length * level.tailLength).toList();
        final hitOutlet = passage != null && next.body.contains(passage);
        if (next.body.contains(target) || hitOutlet) {
          next._hit(Collision.trail, hitOutlet ? passage : target);
          return next;
        }
      }
      if (level.studio.paper.contains(position)) {
        next.collapsed = {...collapsed, position};
      }
      if (level.wraps && !level.contains(position + direction)) {
        next.edgeCrossings++;
      }
      if (tunnel != null) next.usedTransfer = true;
      next.position = tunnel ?? target;
      // A one-way passage carries the incoming heading through the outlet.
      if (passage == null) next._reflect();
      next._enterStudio(target);
      if (next.collision != null) return next;
      next._collect(target);
      if (tunnel != null && tunnel != target) {
        if (level.studio.paper.contains(target)) {
          next.collapsed = {...next.collapsed, target};
        }
        if (passage != null) {
          next.mechanic = next.mechanic.enterOutlet(passage);
          next.direction = direction;
        }
        next._enterStudio(tunnel);
        if (next.collision != null) return next;
        if (passage != null) next._collect(passage);
      }
    }
    next._checkLane(
      next.position,
      (f) => passage != null
          ? lightAt(next, f)
          : tunnel == null
          ? along(f, next.bounced)
          : Point<double>(
              next.position.x.toDouble(),
              next.position.y.toDouble(),
            ),
    );
    if (next.collision != null) return next;
    final goal = level.routeGoal;
    if (goal != null) next.routeProgress = goal.advance(this, next);
    return next;
  }

  // Test arrivals on the shared beat, including motion between cells.
  void _checkLane(Cell cell, Point<double> Function(double) at) {
    if (level.studio.beams.any((b) => b.fires(beat) && b.covers(cell))) {
      if (collision == null) _hit(Collision.beam, cell);
      return;
    }
    if (mechanic.lethal(cell, beat)) {
      _hit(Collision.furnace, cell);
      return;
    }
    for (final sweeper in level.sweepers) {
      for (var sample = 1; sample <= 4; sample++) {
        final f = sample / 4;
        if (contact != null && contact!.fraction <= f) break;
        final light = at(f);
        if (light.distanceTo(sweeper.at(beat - 1 + f)) < 0.5) {
          collision = Collision.sweeper;
          contact = (point: light, fraction: f);
          break;
        }
      }
    }
  }

  Run _advanceBalls() {
    final next = Run._next(this);
    final moved = <BallState>[];
    for (final ball in balls) {
      if (ball.docked) {
        moved.add(
          ball.bounced
              ? BallState(ball.position, ball.direction, docked: true)
              : ball,
        );
        continue;
      }
      final target = ball.position + ball.direction;
      final rebound =
          !level.contains(target) ||
          level.rows[target.y][target.x] == '#' ||
          level.gates[target]?.isOpen(next.beat) == false;
      final cell = rebound ? ball.position : target;
      var heading = ball.direction;
      if (rebound) {
        heading = Cell(-heading.x, -heading.y);
        next.bounced = true;
        next.bounces++;
      } else {
        next._collect(cell);
      }
      final mirror = level.mirrors[cell];
      if (mirror != null) {
        heading = _reflectedDirection(heading, mirror != flipped);
      }
      moved.add(BallState(cell, heading, bounced: rebound));
    }
    // Collect the entire beat before docking. A pickup reached by the last
    // ball can open a well beneath the first ball on this same beat.
    final wellsOpen = next.open;
    next.balls = [
      for (final ball in moved)
        if (!ball.docked && wellsOpen && level.exits.contains(ball.position))
          BallState(
            ball.position,
            ball.direction,
            bounced: ball.bounced,
            docked: true,
          )
        else
          ball,
    ];
    if (level.sweepers.isNotEmpty || level.studio.beams.isNotEmpty) {
      for (final (i, ball) in balls.indexed) {
        if (!ball.docked) {
          next._checkLane(next.balls[i].position, (f) => ballAt(i, next, f));
        }
      }
    }
    next.position = next.balls.first.position;
    next.direction = next.balls.first.direction;
    return next;
  }

  Point<double> ballAt(int index, Run next, double fraction) {
    final ball = balls[index];
    final step = ball.docked
        ? 0.0
        : next.balls[index].bounced
        ? min(fraction, 1 - fraction)
        : fraction;
    return Point(
      ball.position.x + ball.direction.x * step,
      ball.position.y + ball.direction.y * step,
    );
  }

  Point<double> along(double fraction, bool bounce) {
    final f = bounce ? min(fraction, 1 - fraction) : fraction;
    return Point(position.x + direction.x * f, position.y + direction.y * f);
  }

  Point<double> lightAt(Run next, double fraction) {
    if (level.insane) return ballAt(0, next, fraction);
    final target = position + direction;
    if (next.bounced) return along(fraction, true);
    if (transfersTo(next) && fraction > .85) {
      return Point(next.position.x.toDouble(), next.position.y.toDouble());
    }
    if (level.wraps && !level.contains(target) && fraction > .5) {
      return Point(
        target.x % level.width - direction.x * (1 - fraction),
        target.y % level.height - direction.y * (1 - fraction),
      );
    }
    return along(fraction, false);
  }
}
