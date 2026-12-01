import 'dart:math';

/// A chapter's additional board state at one beat. Forecasts and retries can
/// share it because an interaction returns a new state whenever it changes.
class ChapterMechanic {
  const ChapterMechanic();

  bool blocks(Point<int> target, int arrivalBeat) => false;
  bool lethal(Point<int> cell, int beat) => false;
  bool? mirrorAt(Point<int> cell, int beat) => null;
  Iterable<Point<int>> get pivots => const [];
  Iterable<(Point<int>, String)> landmarks(int beat) => const [];
  bool get open => true;

  ChapterMechanic advance(
    Point<int> from,
    Point<int> target,
    Point<int> direction,
    int arrivalBeat,
    bool bounced,
  ) => this;
}
