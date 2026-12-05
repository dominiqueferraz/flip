import 'dart:math';
import 'dart:ui';

import 'levels.dart';

/// Coordinates in the painter are measured in column widths. Row centers can
/// spread out on a tall screen while beads, pivots and strokes stay circular.
class BoardViewport {
  static const _visibleRows = 9;
  static const _minimumRowPitch = .76;

  static double fittedWidth(
    Size space,
    Level level, {
    required bool squareCells,
  }) => min(
    space.width,
    space.height *
        level.width /
        ((level.insane ? level.height : _visibleRows) *
            (squareCells ? 1 : _minimumRowPitch)),
  );

  BoardViewport(
    Size size,
    Level level,
    Point<num> focus, {
    bool useOpeningGrid = false,
  }) : cell = size.width / level.width {
    if (level.insane) {
      // Keep all simultaneous routes in view, including a docked lead ball.
      rowPitch = size.height / (level.height * cell);
      scroll = 0;
      return;
    }
    // On wider displays keep the nine-row introductory course in view.
    // A minimum separation leaves room for adjacent mirrors and their hubs.
    final restingPitch = (size.height / (_visibleRows * cell)).clamp(
      _minimumRowPitch,
      1.0,
    );
    final rows = useOpeningGrid
        ? min(level.height, _visibleRows)
        : level.height;
    rowPitch = max(restingPitch, size.height / (rows * cell));
    final worldHeight = level.height * rowPitch * cell;
    scroll = (center(focus).dy * cell - size.height / 2).clamp(
      0.0,
      max(0.0, worldHeight - size.height),
    );
  }
  final double cell;
  late final double rowPitch, scroll;

  Offset center(Point<num> p) => Offset(p.x + .5, (p.y + .5) * rowPitch);

  /// A pivot's moving ink must fit inside the board and on its own side
  /// of the midpoint to every other pivot, including independent swivels.
  double mirrorClearance(Level level, Cell pivot) {
    final p = center(pivot);
    var radius = min(
      min(p.dx, level.width - p.dx),
      min(p.dy, level.height * rowPitch - p.dy),
    );
    for (final other
        in level.mirrors.keys
            .followedBy(level.amber.keys)
            .followedBy(level.mechanic.pivots)) {
      if (pivot != other) {
        radius = min(radius, (center(other) - p).distance / 2);
      }
    }
    return radius - .05;
  }

  Offset screenCenter(Point<num> p) => center(p) * cell - Offset(0, scroll);
}
