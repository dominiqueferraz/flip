import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';

import 'art.dart';
import 'board_paint.dart';
import 'sunday_ink_paint.dart';
import 'board_viewport.dart';
import 'insane_paint.dart';
import 'levels.dart';
import 'rules.dart';
import 'mechanics/paint.dart';
import 'zen_paint.dart';
import 'studio_zen_paint.dart';
import 'timed_paint.dart';
import 'mechanics/studio_paint.dart';

/// The preview and moving bead sample the same beat transitions as gameplay.
List<Run> preview(Run run) {
  final route = [run];
  while (route.length <= 7 && !route.last.won && route.last.collision == null) {
    route.add(route.last.advance());
  }
  return route;
}

class GameBoard extends StatelessWidget {
  const GameBoard({
    super.key,
    required this.route,
    required this.fraction,
    required this.art,
    required this.flipAge,
    required this.history,
    this.exitDrop = 1,
    this.waitingToLaunch = false,
  });

  final List<Run> route;
  final double fraction;
  final SceneArt art;
  final double flipAge, exitDrop;
  final bool waitingToLaunch;
  final List<Run> history;

  @override
  Widget build(BuildContext context) {
    final asset = art.pieceAtlas;
    return BoardTexture(
      key: ValueKey(asset),
      asset: asset,
      // Keep the scrolling artwork inside the fixed frame. The painter and
      // its accessibility landmarks both lay out in the inset drawing area.
      builder: (image) => Padding(
        padding: const EdgeInsets.all(8),
        child: CustomPaint(
          painter: BoardPainter(
            route,
            fraction,
            art,
            flipAge,
            history,
            texture: image,
            exitDrop: exitDrop,
            waitingToLaunch: waitingToLaunch,
            motion: !MediaQuery.disableAnimationsOf(context),
          ),
        ),
      ),
    );
  }
}

class BoardPainter extends CustomPainter {
  BoardPainter(
    this.route,
    this.fraction,
    this.art,
    this.flipAge,
    this.history, {
    this.texture,
    this.motion = true,
    this.exitDrop = 1,
    this.waitingToLaunch = false,
  });
  final List<Run> history;
  final ui.Image? texture;
  final bool motion;
  final List<Run> route;
  final double fraction;
  final SceneArt art;
  final double flipAge, exitDrop;
  final bool waitingToLaunch;

  Run? get _inkCrash {
    if (!art.parade) return null;
    if (route.first.contact != null) return route.first;
    if (route.length > 1 && route[1].hasHitAt(fraction)) return route[1];
    return null;
  }

  Point<num> get _ballPosition {
    final run = route.first;
    final crash = _inkCrash;
    if (crash != null) return crash.contact!.point;
    return route.length > 1 ? run.lightAt(route[1], fraction) : run.position;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final run = route.first, level = run.level;
    if (size.isEmpty) return;
    final point = _ballPosition;
    final view = BoardViewport(size, level, point, useOpeningGrid: !art.parade);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(0, -view.scroll);
    canvas.scale(view.cell);
    final center = view.center;
    final BoardPaint pieces;
    final image = texture;
    if (art.parade) {
      final pose = InkBlipPose.at(
        route,
        history,
        fraction,
        exitDrop,
        motion: motion,
      );
      pieces = art.insane
          ? InsaneInkPaint(canvas, art, image, motion, view, pose)
          : art.timed && image != null
          ? TimedInkPaint(canvas, art, image, motion, view, pose)
          : SundayInkPaint(canvas, art, image, motion, view, pose);
    } else if (art.insane) {
      pieces = InsaneZenPaint(canvas, art, image, motion, view);
    } else if (art.timed && image != null) {
      pieces = TimedZenPaint(canvas, art, image, motion, view);
    } else if (art.studio && image != null) {
      pieces = StudioZenPaint(canvas, art, image, motion, view);
    } else {
      pieces = ZenPaint(canvas, art, image, motion, view);
    }
    final studio = art.studio || level.studio.beams.isNotEmpty
        ? StudioPaint(canvas, art, texture, view)
        : null;
    final bounds = Rect.fromLTWH(
      0,
      0,
      level.width.toDouble(),
      level.height * view.rowPitch,
    );
    pieces.edge(bounds.deflate(.075), level.wraps);
    canvas.save();
    canvas.clipRect(bounds);
    final activeGroup = run.activeGroup;
    final start = center(level.start);
    final heading = Offset(
      level.direction.x.toDouble(),
      level.direction.y.toDouble(),
    );
    pieces.forecast(route, fraction);
    final inWell = run.won && level.exit != null;
    final crash = _inkCrash;
    if (!inWell && crash == null) {
      pieces.wake(history, route, fraction);
    }
    for (final dock in level.starts) {
      pieces.source(
        center(dock.position),
        Offset(dock.direction.x.toDouble(), dock.direction.y.toDouble()),
      );
    }
    // Neighboring axles can share a visible rod without crossing a play lane.
    final rodInk = art.studio && !art.parade
        ? const Color(0xff927955)
        : art.ink;
    final rod = Paint()
      ..color = rodInk.withValues(alpha: .46)
      ..strokeWidth = (art.parade ? .055 : .027)
      ..strokeCap = StrokeCap.round;
    final dot = Paint()..color = rodInk.withValues(alpha: .36);
    for (final p in level.mirrors.keys) {
      for (final neighbor in [Cell(p.x + 1, p.y), Cell(p.x, p.y + 1)]) {
        if (level.mirrors.containsKey(neighbor)) {
          canvas.drawLine(center(p), center(neighbor), rod);
        }
      }
    }
    for (var y = 0; y < level.height; y++) {
      for (var x = 0; x < level.width; x++) {
        final pos = Cell(x, y), p = center(pos), tile = level.rows[y][x];
        if (!const {'<', '>', '^', 'v'}.contains(tile)) {
          canvas.drawCircle(p, art.parade ? .026 : .017, dot);
        }
        if (level.mirrors.containsKey(pos) || level.amber.containsKey(pos)) {
          final spring = level.amber.containsKey(pos);
          final reversed = spring
              ? level.amber[pos]! != run.turnedAmber.contains(pos)
              : level.mirrors[pos]! != run.flipped;
          final clearance = view.mirrorClearance(level, pos);
          final hit =
              spring &&
              history.isNotEmpty &&
              history.last.turnedAmber.contains(pos) !=
                  run.turnedAmber.contains(pos);
          // Opposing diagonal tips share space on tightly packed boards.
          final dy = reversed ? 1 : -1;
          final crowded = [-1, 1].any((dx) {
            final other = Cell(x + dx, y + dx * dy);
            return level.contains(other) && level.rows[other.y][other.x] != '.';
          });
          final reach = min(crowded ? .45 : .60, (clearance - .045) / sqrt2);
          pieces.mirror(
            p,
            reversed,
            spring,
            flipAge,
            hit ? fraction : null,
            reach,
            clearance,
          );
        } else if (tile == '#') {
          pieces.wall(p);
        } else if (tile == 'g' && !run.broken.contains(pos)) {
          final contact =
              route.length > 1 &&
              route[1].broken.contains(pos) &&
              fraction >= .5;
          pieces.glass(
            p,
            contact ? (motion ? .25 + (fraction - .5) * 1.5 : 1) : 0,
          );
        } else if (tile == 'g' &&
            history.isNotEmpty &&
            !history.last.broken.contains(pos)) {
          pieces.fracture(p, fraction);
        } else if (level.numbered[pos] case final group?) {
          if (!run.numberedTaken.contains(pos)) {
            pieces.numberedPickup(
              p,
              group,
              active: group == activeGroup,
              violet: level.groupTint(group),
            );
          }
        } else if (level.bits.contains(pos) && !run.collected.contains(pos)) {
          pieces.bit(p, violet: level.bitTints[pos]);
        } else if (tile == 'a' || tile == 'b') {
          pieces.tintRing(p, tile == 'b');
        } else if (tile == 'A' || tile == 'B') {
          pieces.bar(p, tile == 'B', (tile == 'B') == run.violet);
        } else if (level.tunnels.containsKey(pos)) {
          pieces.tunnel(p);
        } else if (level.latches.containsKey(pos)) {
          pieces.latch(p, level.latches[pos]!, run.charges[pos] ?? 0);
        } else if (tile == 'E') {
          pieces.exit(p, run.open);
        }
      }
    }
    studio?.board(run);
    paintChapterPieces(pieces, art, run, fraction);
    for (final entry in level.gates.entries) {
      pieces.gate(center(entry.key), entry.value.isOpen(run.beat + 1));
    }
    final sweeperBeat = crash == null
        ? run.beat + fraction
        : crash.beat - 1 + crash.contact!.fraction;
    for (final w in level.sweepers) {
      pieces.sweeper(center(w.start), center(w.end), center(w.at(sweeperBeat)));
    }
    studio?.beams(crash ?? run);
    final bead = center(point);
    var previous = run.position;
    if (run.body.isNotEmpty) {
      pieces.ribbon(center(previous), bead, bounds, level.wraps);
    }
    for (final p in run.body) {
      pieces.ribbon(center(previous), center(p), bounds, level.wraps);
      previous = p;
    }
    if (pieces is InsaneSurfaces) {
      pieces.drawBalls(route, history, fraction, exitDrop);
    } else if (inWell) {
      if (motion && exitDrop < 1) {
        pieces.sinkingBead(bead, exitDrop, () {
          if (run.shielded) studio?.protectedRim(Offset.zero);
          pieces.bead(Offset.zero, run.violet);
        });
      }
    } else if (!waitingToLaunch && (run.collision == null || art.parade)) {
      // Complete the reveal before a first-beat wrap, bounce or mirror hit.
      if (motion && run.beat == 0 && fraction < .5 && crash == null) {
        pieces.emergingBead(start, heading, bead, run.violet, fraction * 2);
      } else {
        if (run.shielded) studio?.protectedRim(bead);
        pieces.bead(bead, run.violet);
      }
    }
    canvas.restore();
    canvas.restore();
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder => (Size size) {
    if (size.isEmpty) return [];
    final run = route.first, level = run.level;
    final view = BoardViewport(
      size,
      level,
      _ballPosition,
      useOpeningGrid: !art.parade,
    );
    String direction(Cell d) => switch ((d.x, d.y)) {
      (1, _) => 'right',
      (-1, _) => 'left',
      (_, 1) => 'down',
      _ => 'up',
    };
    final landmarks = [
      if (level.insane) ...[
        for (final (i, dock) in level.starts.indexed)
          (
            dock.position,
            '${ballMarkNames[i]} launch dock, points ${direction(dock.direction)}',
          ),
        for (final (i, ball) in run.balls.indexed)
          (
            ball.position,
            '${ballMarkNames[i]} ball, ${ball.docked
                ? "docked"
                : waitingToLaunch
                ? "ready"
                : "moving ${direction(ball.direction)}"}',
          ),
        for (final p in level.bits.difference(run.collected))
          (p, level.hasBonusPickup ? 'Bonus pickup' : 'Shared pickup'),
        for (final mirror in level.mirrors.entries)
          (
            mirror.key,
            'Linked mirror, slopes ${mirror.value != run.flipped ? "down" : "up"} to the right',
          ),
      ] else
        (level.start, 'Launch dock, points ${direction(level.direction)}'),
      for (final entry in level.numbered.entries)
        if (!run.numberedTaken.contains(entry.key))
          (
            entry.key,
            'Pickup group ${entry.value}, ${run.activeGroup == entry.value ? "active" : "waiting"}'
                '${switch (level.groupTint(entry.value)) {
                  true => ", violet",
                  false => ", ivory",
                  null => "",
                }}',
          ),
      for (final entry in level.gates.entries)
        (
          entry.key,
          entry.value.isOpen(run.beat + 1)
              ? 'Gate open next beat'
              : 'Gate closed next beat',
        ),
      for (final sweeper in level.sweepers) ...[
        (sweeper.start, 'Sweeper track start'),
        (sweeper.end, 'Sweeper track end'),
      ],
      ...chapterLandmarks(run, art),
      for (final (cell, label) in run.studioLandmarks)
        (
          cell,
          art.timed && level.studio.needles.contains(cell)
              ? '${art.setting!.timedObstacles!.spikes}, puncture hazard'
              : label,
        ),
      if (run.shielded) (run.position, 'Shielded, one puncture protected'),
      for (final entry in level.bitTints.entries)
        if (!run.collected.contains(entry.key))
          (entry.key, entry.value ? 'Violet pickup' : 'Ivory pickup'),
      for (final well in level.exits)
        (well, 'Exit well, ${run.open ? "open" : "closed"}'),
    ];
    final labelsByCell = <Cell, List<String>>{};
    for (final (cell, label) in landmarks) {
      (labelsByCell[cell] ??= []).add(label);
    }
    final visible = Offset.zero & size;
    return [
      for (final MapEntry(key: cell, value: labels) in labelsByCell.entries)
        if (visible.contains(view.screenCenter(cell)))
          CustomPainterSemantics(
            key: ValueKey(cell),
            rect: Rect.fromCircle(
              center: view.screenCenter(cell),
              radius: .44 * view.cell,
            ).intersect(visible),
            properties: SemanticsProperties(
              label: labels.join('. '),
              textDirection: TextDirection.ltr,
            ),
          ),
    ];
  };

  @override
  bool shouldRepaint(BoardPainter old) =>
      old.route != route ||
      old.fraction != fraction ||
      old.exitDrop != exitDrop ||
      old.waitingToLaunch != waitingToLaunch ||
      old.flipAge != flipAge ||
      old.texture != texture ||
      old.history != history ||
      old.motion != motion ||
      old.art.style != art.style ||
      old.art.chapter != art.chapter;
}
