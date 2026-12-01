import 'dart:math';

import '../chapter_mechanic.dart';

/// A fresh brick takes one horizontal hit and one vertical hit, in either order.
enum BrickFace { fresh, needsHorizontal, needsVertical }

class Masonry extends ChapterMechanic {
  Masonry(Map<String, dynamic> data)
    : bricks = {
        for (final (y, row) in (data['rows'] as List).cast<String>().indexed)
          for (var x = 0; x < row.length; x++)
            if (row[x] == 'M') Point(x, y): BrickFace.fresh,
      };

  Masonry._(this.bricks);
  final Map<Point<int>, BrickFace> bricks;

  @override
  bool get open => bricks.isEmpty;

  @override
  bool blocks(Point<int> target, int arrivalBeat) => bricks.containsKey(target);

  @override
  Masonry advance(
    Point<int> from,
    Point<int> target,
    Point<int> direction,
    int arrivalBeat,
    bool bounced,
  ) {
    final face = bricks[target];
    if (!bounced || face == null) return this;
    final missing = direction.x == 0
        ? BrickFace.needsHorizontal
        : BrickFace.needsVertical;
    if (face == missing) return this;
    final remaining = Map.of(bricks);
    if (face == BrickFace.fresh) {
      remaining[target] = missing;
    } else {
      remaining.remove(target);
    }
    return Masonry._(remaining);
  }

  @override
  Iterable<(Point<int>, String)> landmarks(int beat) sync* {
    for (final entry in bricks.entries) {
      yield (
        entry.key,
        switch (entry.value) {
          BrickFace.fresh => 'Brick, needs a horizontal and a vertical hit',
          BrickFace.needsHorizontal => 'Cracked brick, hit from either side',
          BrickFace.needsVertical => 'Cracked brick, hit from above or below',
        },
      );
    }
  }
}
