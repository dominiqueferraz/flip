import 'dart:math';
import 'dart:ui';

import 'levels.dart';

/// Coordinates in the painter are measured in column widths. Row centers can
/// spread out on a tall screen while beads, pivots and strokes stay circular.
class BoardViewport {
  BoardViewport(Size size, Level level, Point<num> focus)
    : cell = size.width / level.width {
    // On wider displays keep the nine-row introductory course in view.
    // A minimum separation leaves room for adjacent mirrors and their hubs.
    final restingPitch = (size.height / (9 * cell)).clamp(.76, 1.0);
    rowPitch = max(restingPitch, size.height / (level.height * cell));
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
