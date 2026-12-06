import 'levels.dart';
import 'mechanics/fault_lines.dart';
import 'mechanics/freight.dart';
import 'mechanics/switchboard.dart';
import 'rules.dart';

enum Discovery {
  latch(
    'Opened Latches on 2 Boards',
    'Open a latch on two different boards.',
    target: 2,
  ),
  wrap(
    'Wrapped on 3 Boards',
    'Wrap across an edge and finish three different trail boards.',
    target: 3,
  ),
  block(
    'Rebounded on 3 Boards',
    'Rebound off a block and finish three different timed boards.',
    target: 3,
  ),
  floor(
    'Bounced on Fragile Ground',
    'Rebound on a fragile tile, then leave it safely.',
  ),
  climb(
    'Climbed with Gravity Reversed',
    'Reverse gravity and use a shaft to climb.',
  ),
  twoWays(
    'Solved Corner Two Ways',
    'Finish Corner at par and take the pickup detour on another run.',
    board: 'flip-2',
  ),
  shortcut(
    'Took Both Tunnel Routes',
    'Solve Hidden Hinge both through the tunnel and around it.',
    board: 'swivel-10',
  ),
  backboard(
    'Banked off a Switch Wall',
    'Use a solid switch wall to bank your shot and finish.',
    board: 'switchboard-9',
  ),
  doorstop(
    'Stopped Cargo with Cargo',
    'Use one parked load to stop the other and finish the delivery.',
    board: 'freight-14',
  ),
  twoTone(
    'Filled the Two-Tone Ring',
    'Complete the ring of ivory and violet pickups on Violet Fringe.',
    board: 'color-19',
  ),
  rainCheck(
    'Reclaimed a Spare Shield',
    'Pass a spare shield while protected, then return for it after a puncture.',
    board: 'shield-4',
  ),
  roundTrip(
    'Rode Gravity Both Ways',
    'Ride gravity up and then down in one successful run.',
    board: 'gravity-4',
  ),
  quiet(
    'Crossed on a Quiet Beat',
    'Travel straight through a quiet directional tile and finish.',
    board: 'stamp-2',
  ),
  comeBack(
    'Crossed the Opened Seam',
    'Start the break, move away, then cross the seam it opened.',
    board: 'fault_lines-16',
  ),
  handoff(
    'Handed Off a Mirror',
    'Turn a shared mirror between two balls arriving from different directions, then dock them all.',
    board: 'insane-6-11',
  );

  const Discovery(this.title, this.description, {this.target = 1, this.board});
  final String title, description;
  final int target;
  final String? board;
  bool get secret => board != null;
}

/// The chapter opener has its own discovery. Every other board has at most
/// one interaction to track, independent of edition and past awards.
Discovery? boardDiscovery(Chapter chapter, Level level) {
  if (chapter.levels.first.id == level.id || level.id.startsWith('playtest-')) {
    return null;
  }
  for (final discovery in Discovery.values) {
    if (discovery.board == level.id) return discovery;
  }
  if (level.studio.paper.isNotEmpty) return Discovery.floor;
  if (level.studio.rings.isNotEmpty && level.studio.shafts.isNotEmpty) {
    return Discovery.climb;
  }
  if (level.timed && level.rows.any((row) => row.contains('#'))) {
    return Discovery.block;
  }
  if (level.wraps) return Discovery.wrap;
  if (level.latches.isNotEmpty) return Discovery.latch;
  return null;
}

/// Observes only committed beats, never the simulated route preview.
class DiscoveryRun {
  DiscoveryRun(this.kind);
  final Discovery? kind;
  bool observed = false,
      _lifted = false,
      _startedSeam = false,
      _leftSeam = false;
  Cell? _floor, _spare;
  final _mirrorVisits = <Cell, Set<(int, bool, Cell)>>{};

  void step(Run before, Run after) {
    if (observed || kind == null || after.collision != null) return;
    final level = after.level, cell = after.position, tiles = level.studio;
    final target = before.targetCell;
    switch (kind!) {
      case Discovery.latch:
        observed =
            level.latches[cell] != null &&
            after.charges[cell] == level.latches[cell];
      case Discovery.wrap:
        observed = after.edgeCrossings > 0;
      case Discovery.block:
        observed =
            after.bounced &&
            level.contains(target) &&
            level.rows[target.y][target.x] == '#';
      case Discovery.floor:
        if (after.bounced && tiles.paper.contains(cell)) _floor = cell;
        observed = _floor != null && after.collapsed.contains(_floor);
      case Discovery.climb:
      case Discovery.roundTrip:
        if (!after.bounced && tiles.shafts.contains(cell)) {
          if (after.inverted) _lifted = true;
          observed = _lifted && (kind == Discovery.climb || !after.inverted);
        }
      case Discovery.backboard:
        observed =
            after.bounced &&
            before.mechanic is Switchboard &&
            before.mechanic.blocks(target, after.beat);
      case Discovery.doorstop:
        final freight = before.mechanic as Freight;
        final stop = target + before.direction;
        observed =
            after.bounced &&
            freight.crates.contains(target) &&
            freight.crates.contains(stop) &&
            freight.sockets.contains(stop);
      case Discovery.rainCheck:
        if (!after.bounced &&
            before.shielded &&
            tiles.shields.contains(cell) &&
            !after.usedShields.contains(cell)) {
          _spare = cell;
        }
        observed = _spare != null && after.usedShields.contains(_spare);
      case Discovery.quiet:
        final stamp = tiles.stamps[cell];
        observed =
            !after.bounced &&
            stamp != null &&
            !stamp.fires(after.beat) &&
            after.direction == before.direction;
      case Discovery.comeBack:
        final seam = before.mechanic as FaultLines;
        if (after.bounced && seam.seams.any((s) => s.first == target)) {
          _startedSeam = true;
        } else if (_startedSeam && !after.bounced) {
          if (!seam.locations.containsKey(cell)) _leftSeam = true;
          observed = _leftSeam && seam.locations.containsKey(cell);
        }
      case Discovery.handoff:
        for (final (i, ball) in after.balls.indexed) {
          final prior = before.balls[i];
          if (prior.docked ||
              ball.bounced ||
              !level.mirrors.containsKey(ball.position)) {
            continue;
          }
          final visits = _mirrorVisits.putIfAbsent(ball.position, () => {});
          observed |= visits.any(
            (v) =>
                v.$1 != i && v.$2 != before.flipped && v.$3 != prior.direction,
          );
          visits.add((i, before.flipped, prior.direction));
        }
      case Discovery.twoTone:
        observed = after.collected.containsAll(level.bitTints.keys);
      case Discovery.shortcut:
      case Discovery.twoWays:
        break; // Compare the two successful routes across finishes.
    }
  }

  bool get immediate =>
      observed &&
      (kind == Discovery.latch ||
          kind == Discovery.floor ||
          kind == Discovery.climb);

  int finishEvidence(Run run) {
    if (!run.won) return 0;
    return switch (kind) {
      Discovery.shortcut => run.usedTransfer ? 1 : 2,
      Discovery.twoWays =>
        run.taps <= run.level.par
            ? 1
            : run.collected.length == run.level.bits.length
            ? 2
            : 0,
      _ => observed ? 1 : 0,
    };
  }
}
