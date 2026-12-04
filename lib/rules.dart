import 'dart:math';

import 'chapter_mechanic.dart';
import 'levels.dart';

const finishStar = 1;

enum Collision { trail, sweeper, furnace }

class Run {
  Run(this.level)
    : mechanic = level.mechanic,
      position = level.start,
      direction = level.direction;

  Run._next(Run previous)
    : level = previous.level,
      mechanic = previous.mechanic,
      position = previous.position,
      direction = previous.direction,
      beat = previous.beat + 1,
      flipped = previous.flipped,
      violet = previous.violet,
      taps = previous.taps,
      bounces = previous.bounces,
      collected = previous.collected,
      broken = previous.broken,
      charges = previous.charges,
      turnedAmber = previous.turnedAmber,
      body = previous.body;

  final Level level;
  ChapterMechanic mechanic;
  Cell position, direction;
  int beat = 0, taps = 0, bounces = 0;
  bool flipped = false, violet = false, bounced = false;
  Set<Cell> collected = {}, broken = {}, turnedAmber = {};
  Map<Cell, int> charges = {};
  List<Cell> body = [];
  Collision? collision;
  ({Point<num> point, double fraction})? contact;

  bool hasHitAt(double fraction) =>
      contact != null && fraction >= contact!.fraction;

  void flip() {
    flipped = !flipped;
    taps++;
  }

  bool get open =>
      mechanic.open &&
      broken.length == level.glass.length &&
      (!level.needsBits || collected.length == level.bits.length) &&
      level.latches.entries.every((e) => charges[e.key] == e.value);
  bool get won =>
      beat > 0 &&
      collision == null &&
      open &&
      (level.exit == null || position == level.exit);

  int starsAt(Duration activeTime) {
    if (!won) return 0;
    final second = level.optionalBits
        ? collected.length == level.bits.length
        : level.timeStarSeconds != null
        ? activeTime <= Duration(seconds: level.timeStarSeconds!)
        : bounces == 0;
    return finishStar | (second ? 2 : 0) | (taps <= level.par ? 4 : 0);
  }

  void _reflect() {
    final mirror = level.mirrors[position], spring = level.amber[position];
    final automatic = mechanic.mirrorAt(position, beat);
    if (mirror == null && spring == null && automatic == null) return;
    final backslash =
        automatic ??
        (mirror != null
            ? mirror != flipped
            : spring! != turnedAmber.contains(position));
    direction = backslash
        ? Cell(direction.y, direction.x)
        : Cell(-direction.y, -direction.x);
    if (spring != null) {
      turnedAmber = {...turnedAmber};
      if (!turnedAmber.remove(position)) turnedAmber.add(position);
    }
  }

  Cell get targetCell {
    final target = position + direction;
    return level.wraps
        ? Cell(target.x % level.width, target.y % level.height)
        : target;
  }

  Run advance() {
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
    final tunnel = level.tunnels[target];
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
        if (next.body.contains(target)) {
          next.collision = Collision.trail;
          next.contact = (point: target, fraction: 1);
          return next;
        }
      }
      next.position = tunnel ?? target;
      next._reflect();
      if (tile == 'a' || tile == 'b') next.violet = tile == 'b';
      final count = charges[target] ?? 0;
      if (count < (level.latches[target] ?? 0)) {
        next.charges = {...charges, target: count + 1};
      }
      final tint = level.bitTints[target];
      if (level.bits.contains(target) &&
          !collected.contains(target) &&
          (tint == null || tint == next.violet)) {
        next.collected = {...collected, target};
      }
    }
    if (next.mechanic.lethal(next.position, next.beat)) {
      next.collision = Collision.furnace;
      next.contact = (point: next.position, fraction: 1);
      return next;
    }
    for (final sweeper in level.sweepers) {
      for (var sample = 1; sample <= 4; sample++) {
        final f = sample / 4;
        final light = tunnel == null
            ? along(f, next.bounced)
            : Point<double>(
                next.position.x.toDouble(),
                next.position.y.toDouble(),
              );
        if (light.distanceTo(sweeper.at(beat + f)) < 0.5) {
          next.collision = Collision.sweeper;
          next.contact = (point: light, fraction: f);
          return next;
        }
      }
    }
    return next;
  }

  Point<double> along(double fraction, bool bounce) {
    final f = bounce ? min(fraction, 1 - fraction) : fraction;
    return Point(position.x + direction.x * f, position.y + direction.y * f);
  }

  Point<double> lightAt(Run next, double fraction) {
    final target = position + direction;
    if (next.bounced) return along(fraction, true);
    if (level.tunnels.containsKey(targetCell) && fraction > .85) {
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
