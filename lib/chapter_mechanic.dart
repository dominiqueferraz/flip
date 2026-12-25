import 'dart:math';

/// A chapter's additional board state at one beat. Forecasts and retries can
/// share it because an interaction returns a new state whenever it changes.
class ChapterMechanic {
  const ChapterMechanic();

  Iterable<ChapterMechanic> get pieces => [this];

  T? piece<T extends ChapterMechanic>() => this is T ? this as T : null;

  bool blocks(Point<int> target, int arrivalBeat) => false;
  bool lethal(Point<int> cell, int beat) => false;
  bool? mirrorAt(Point<int> cell, int beat) => null;
  Iterable<Point<int>> get pivots => const [];
  Iterable<(Point<int>, String)> landmarks(int beat) => const [];
  bool get open => true;

  // Waiting numbers still occupy their cells on an early pass.
  ChapterMechanic collectNumber(Point<int> cell) => this;

  // Entry effects at the outlet happen on the same beat as the inlet.
  // Scheduled pieces have already advanced for this beat.
  ChapterMechanic enterOutlet(Point<int> cell) => this;

  ChapterMechanic advanceAlongside(
    ChapterMechanic other,
    Point<int> from,
    Point<int> target,
    Point<int> direction,
    int arrivalBeat,
    bool bounced,
  ) => advance(from, target, direction, arrivalBeat, bounced);

  ChapterMechanic advance(
    Point<int> from,
    Point<int> target,
    Point<int> direction,
    int arrivalBeat,
    bool bounced,
  ) => this;
}

/// Every piece sees the same incoming beat. All objectives must be open.
class MixedMechanic extends ChapterMechanic {
  const MixedMechanic(this.pieces);

  @override
  final List<ChapterMechanic> pieces;

  @override
  T? piece<T extends ChapterMechanic>() => pieces.whereType<T>().firstOrNull;

  @override
  bool get open => pieces.every((p) => p.open);

  @override
  bool blocks(Point<int> target, int arrivalBeat) =>
      pieces.any((p) => p.blocks(target, arrivalBeat));

  @override
  bool lethal(Point<int> cell, int beat) =>
      pieces.any((p) => p.lethal(cell, beat));

  @override
  bool? mirrorAt(Point<int> cell, int beat) {
    for (final piece in pieces) {
      final mirror = piece.mirrorAt(cell, beat);
      if (mirror != null) return mirror;
    }
    return null;
  }

  @override
  Iterable<Point<int>> get pivots => pieces.expand((p) => p.pivots);

  @override
  Iterable<(Point<int>, String)> landmarks(int beat) =>
      pieces.expand((p) => p.landmarks(beat));

  @override
  ChapterMechanic collectNumber(Point<int> cell) =>
      _updated((piece) => piece.collectNumber(cell));

  @override
  ChapterMechanic enterOutlet(Point<int> cell) =>
      _updated((piece) => piece.enterOutlet(cell));

  @override
  ChapterMechanic advance(
    Point<int> from,
    Point<int> target,
    Point<int> direction,
    int arrivalBeat,
    bool bounced,
  ) => _updated(
    (piece) => piece.advanceAlongside(
      this,
      from,
      target,
      direction,
      arrivalBeat,
      bounced,
    ),
  );

  ChapterMechanic _updated(ChapterMechanic Function(ChapterMechanic) update) {
    List<ChapterMechanic>? changed;
    for (final (index, piece) in pieces.indexed) {
      final next = update(piece);
      if (!identical(piece, next)) (changed ??= List.of(pieces))[index] = next;
    }
    return changed == null ? this : MixedMechanic(changed);
  }
}
