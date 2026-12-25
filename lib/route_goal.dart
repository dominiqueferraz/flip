import 'levels.dart';
import 'mechanics/clockwork.dart';
import 'mechanics/fault_lines.dart';
import 'mechanics/freight.dart';
import 'mechanics/furnace.dart';
import 'mechanics/masonry.dart';
import 'mechanics/switchboard.dart';
import 'rules.dart';

enum RouteGoal {
  cleanSequence,
  pickupsBeforeOne,
  latchPasses,
  wallBank,
  everyMirror,
  linkedHits,
  bounceLimit,
  glassBreak,
  openGate,
  besideSweeper,
  amberHits,
  everyAmber,
  returnToAmber,
  firstPickup,
  lastPickup,
  cleanStrikes,
  sideFirst,
  crossSeam,
  seamHits,
  wallSwaps,
  switchBank,
  delivery,
  ventWarning,
  clockHits,
  bothAngles,
  besideNeedle,
  beamWarning,
  takePassage,
  allFloors,
  cleanFloor,
  bothDirections,
  cleanShaft,
  inversions,
  spendShield,
  cleanShield,
  bothStates,
  cleanStamp;

  String label(Level l, {required bool ink}) {
    final n = l.starLimit;
    final clock = ink ? 'clock' : 'ginkgo';
    final shaft = ink ? 'shaft' : 'stone';
    final stamp = ink ? 'nozzle' : 'print';
    final seam = ink ? 'seam' : 'kelp';
    final cargo = ink ? 'Park cargo' : 'Settle seeds';
    String cap(String noun) => 'At most $n $noun${n == 1 ? "" : "s"}';
    String checkpoint(String verb) => n == 0
        ? '$verb before a bounce'
        : '$verb in $n ${n == 1 ? "bounce" : "bounces"} or fewer';
    return switch (this) {
      cleanSequence => 'No bounces between numbers',
      pickupsBeforeOne =>
        l.bits.length == 1
            ? 'Plain pickup before 1'
            : 'All plain pickups before 1',
      latchPasses => '$n latch ${n == 1 ? "pass" : "passes"} only',
      wallBank => 'Bank off a wall',
      everyMirror => 'Hit every linked mirror',
      linkedHits => cap('linked hit'),
      bounceLimit => cap('bounce'),
      glassBreak => checkpoint('Break all glass'),
      openGate => 'Pass a gate, no gate bounces',
      besideSweeper => 'Pass beside a sweeper',
      amberHits => cap('amber hit'),
      everyAmber => 'Hit every amber mirror',
      returnToAmber => 'Revisit an amber mirror',
      firstPickup || lastPickup =>
        '${l.pickupSide!} pickup ${this == firstPickup ? "first" : "last"}',
      cleanStrikes => ink ? '2 hits per brick' : '2 hits per fruit',
      sideFirst =>
        ink ? 'First brick hit from side' : 'First fruit hit from side',
      crossSeam => 'Cross opened $seam',
      seamHits => cap('$seam hit'),
      wallSwaps => n == 0 ? 'No wall swaps' : cap('wall swap'),
      switchBank => ink ? 'Bank off a striped wall' : 'Bank off bamboo',
      delivery => '$cargo by bounce $n',
      ventWarning => ink ? 'Cross a flashing vent' : 'Cross a swelling bud',
      clockHits => cap('$clock hit'),
      bothAngles => 'Use both $clock angles',
      besideNeedle =>
        n == 0 ? 'Never beside tips' : "${cap('beat')} beside tips",
      beamWarning => ink ? 'Cross a dashed beam' : 'Cross a dashed stroke',
      takePassage => ink ? 'Use the hatch' : 'Use the fold',
      allFloors => ink ? 'Break all ice' : 'Tear all paper',
      cleanFloor => checkpoint(ink ? 'Leave ice' : 'Leave paper'),
      bothDirections => 'Ride up and down',
      cleanShaft => checkpoint('Ride $shaft'),
      inversions => 'At most $n ring ${n == 1 ? "entry" : "entries"}',
      spendShield => ink ? 'Spend a capsule' : 'Spend a coat',
      cleanShield => checkpoint(ink ? 'Spend capsule' : 'Spend coat'),
      bothStates => 'Use both $stamp states',
      cleanStamp => checkpoint(ink ? 'Fire nozzle' : 'Use active print'),
    };
  }

  // Only the active goal observes a beat. A forecast advances its own copy of
  // this integer, just like the run's bounce count.
  int advance(Run before, Run after) {
    final l = after.level,
        s = l.studio,
        p = after.position,
        target = before.targetCell;
    final previous = before.routeProgress;
    final entered = !after.bounced;
    int count(bool event) => previous + (event ? 1 : 0);
    int flag(bool event) => previous | (event ? 1 : 0);
    int mark(Map<Cell, bool> mirrors) {
      if (mirrors.containsKey(p)) {
        for (final (index, pivot) in mirrors.keys.indexed) {
          if (p == pivot) return previous | (1 << index);
        }
      }
      return previous;
    }

    // Zero means no visit. Store the last qualifying contact, so later
    // rebounds on the way to the exit are free.
    int checkpoint(bool event) => event ? after.bounces + 1 : previous;
    switch (this) {
      case cleanSequence:
        return flag(
          after.bounces > before.bounces &&
              before.numberedTaken.isNotEmpty &&
              before.numberedTaken.length < l.numbered.length,
        );
      case pickupsBeforeOne:
        return flag(
          after.numberedTaken.isEmpty &&
              after.collected.length == l.bits.length,
        );
      case latchPasses:
        return count(entered && l.latches.containsKey(p));
      case wallBank:
        return flag(
          after.bounced &&
              l.contains(target) &&
              l.rows[target.y][target.x] == '#',
        );
      case everyMirror:
        return mark(l.mirrors);
      case linkedHits:
        return count(l.mirrors.containsKey(p));
      case bounceLimit:
        return after.bounces;
      case glassBreak:
        return checkpoint(after.broken != before.broken);
      case openGate:
        return l.gates.containsKey(target)
            ? previous | (entered ? 1 : 2)
            : previous;
      case besideSweeper:
        return flag(
          l.sweepers.any((sw) {
            final at = sw.at(after.beat.toDouble());
            return (at.x - p.x).abs() + (at.y - p.y).abs() == 1;
          }),
        );
      case amberHits:
        return count(l.amber.containsKey(p));
      case everyAmber:
        return mark(l.amber);
      case returnToAmber:
        return flag(before.turnedAmber.contains(p));
      case firstPickup:
      case lastPickup:
        if (after.collected == before.collected ||
            (this == firstPickup && before.collected.isNotEmpty)) {
          return previous;
        }
        int rank(Cell cell) => switch (l.pickupSide) {
          'Top' => cell.y,
          'Bottom' => -cell.y,
          'Left' => cell.x,
          'Right' => -cell.x,
          _ => throw StateError('Missing pickup side on ${l.id}'),
        };
        return l.bits.every((c) => rank(p) <= rank(c)) ? 1 : 0;
      case cleanStrikes:
      case sideFirst:
        final brick = before.mechanic.piece<Masonry>()!.bricks[target];
        if (brick == null) return previous;
        if (this == sideFirst) {
          if (previous != 0) return previous;
          return before.direction.x != 0 ? 1 : 2;
        }
        return count(brick == after.mechanic.piece<Masonry>()!.bricks[target]);
      case crossSeam:
      case seamHits:
        if (!before.mechanic.piece<FaultLines>()!.locations.containsKey(
          target,
        )) {
          return previous;
        }
        return this == crossSeam ? flag(entered) : count(!entered);
      case wallSwaps:
        return count(
          before.mechanic.piece<Switchboard>()!.switched !=
              after.mechanic.piece<Switchboard>()!.switched,
        );
      case switchBank:
        return flag(
          before.mechanic.piece<Switchboard>()!.blocks(target, after.beat),
        );
      case delivery:
        return checkpoint(
          after.mechanic.piece<Freight>()!.pushBeat == after.beat,
        );
      case ventWarning:
        return flag(
          after.mechanic.piece<Furnace>()!.vents[p]?.warns(after.beat) == true,
        );
      case clockHits:
      case bothAngles:
        final angle = after.mechanic.piece<Clockwork>()!.mirrorAt(
          p,
          after.beat,
        );
        if (angle == null) return previous;
        return this == clockHits ? previous + 1 : previous | (angle ? 1 : 2);
      case besideNeedle:
        return count(
          s.needles.any((c) => (p.x - c.x).abs() + (p.y - c.y).abs() == 1),
        );
      case beamWarning:
        return flag(s.beams.any((b) => b.covers(p) && b.warns(after.beat)));
      case takePassage:
        return flag(entered && s.passages.containsKey(target));
      case allFloors:
        return after.collapsed.length;
      case cleanFloor:
        return checkpoint(after.collapsed != before.collapsed);
      case bothDirections:
      case cleanShaft:
        if (!entered || !s.shafts.contains(p)) return previous;
        return this == cleanShaft
            ? checkpoint(true)
            : previous | (after.inverted ? 1 : 2);
      case inversions:
        return count(after.inverted != before.inverted);
      case spendShield:
      case cleanShield:
        final spent = before.shielded && !after.shielded;
        return this == cleanShield ? checkpoint(spent) : flag(spent);
      case bothStates:
      case cleanStamp:
        final stamp = s.stamps[p];
        if (!entered || stamp == null) return previous;
        final active = stamp.fires(after.beat);
        return this == cleanStamp
            ? checkpoint(active)
            : previous | (active ? 1 : 2);
    }
  }

  bool earned(Run run) {
    final l = run.level, n = run.routeProgress;
    return switch (this) {
      latchPasses ||
      linkedHits ||
      bounceLimit ||
      amberHits ||
      seamHits ||
      wallSwaps ||
      clockHits ||
      besideNeedle ||
      inversions => n <= l.starLimit,
      everyMirror => n == (1 << l.mirrors.length) - 1,
      everyAmber => n == (1 << l.amber.length) - 1,
      cleanSequence || cleanStrikes => n == 0,
      allFloors => n == l.studio.paper.length,
      bothStates || bothAngles || bothDirections => n == 3,
      glassBreak ||
      delivery ||
      cleanFloor ||
      cleanShaft ||
      cleanShield ||
      cleanStamp => n > 0 && n <= l.starLimit + 1,
      _ => n == 1,
    };
  }
}
