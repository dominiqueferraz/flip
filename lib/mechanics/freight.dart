import 'dart:math';

import '../chapter_mechanic.dart';
import '../studio_tiles.dart';

/// A crate rolls one square away from the light. The light always rebounds,
/// including when another crate or a piece of fixed hardware stops the push.
class Freight extends ChapterMechanic {
  factory Freight(Map<String, dynamic> data) {
    final rows = (data['rows'] as List).cast<String>();
    final floor = <Point<int>>{},
        crates = <Point<int>>{},
        sockets = <Point<int>>{};
    final removable = <Point<int>>{};
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        final tile = rows[y][x], cell = Point(x, y);
        if ('.CS*M'.contains(tile)) floor.add(cell);
        if (tile == 'C' || tile == '*') crates.add(cell);
        if (tile == 'S' || tile == '*') sockets.add(cell);
        if (tile == 'g' || tile == 'o') removable.add(cell);
      }
    }
    for (final hardware in [
      ...?data['gates'] as List?,
      ...?data['vents'] as List?,
    ]) {
      final cell = Point<int>(hardware['x'], hardware['y']);
      floor.remove(cell);
      removable.remove(cell);
    }
    final fixtures = StudioTiles(data).fixtures;
    floor.removeAll(fixtures);
    removable.removeAll(fixtures);
    if (crates.isEmpty || crates.length != sockets.length) {
      throw FormatException(
        'Freight requires one socket per crate: ${data['id']}',
      );
    }
    return Freight._(floor, crates, sockets, removable);
  }

  Freight._(
    this.floor,
    this.crates,
    this.sockets,
    this.removable, {
    this.pushedFrom,
    this.pushedTo,
    this.pushBeat,
  });

  final Set<Point<int>> floor, crates, sockets, removable;
  final Point<int>? pushedFrom, pushedTo;
  final int? pushBeat;

  @override
  bool blocks(Point<int> target, int arrivalBeat) => crates.contains(target);

  @override
  Freight collectNumber(Point<int> cell) =>
      Freight._({...floor, cell}, crates, sockets, removable);

  @override
  bool get open => sockets.every(crates.contains);

  @override
  Freight advanceAlongside(
    ChapterMechanic other,
    Point<int> from,
    Point<int> target,
    Point<int> direction,
    int arrivalBeat,
    bool bounced,
  ) {
    if (crates.contains(target) &&
        other.blocks(target + direction, arrivalBeat)) {
      return this;
    }
    return advance(from, target, direction, arrivalBeat, bounced);
  }

  @override
  Freight advance(
    Point<int> from,
    Point<int> target,
    Point<int> direction,
    int arrivalBeat,
    bool bounced,
  ) {
    if (removable.contains(target)) {
      return Freight._(
        {...floor, target},
        crates,
        sockets,
        {...removable}..remove(target),
      );
    }
    if (!bounced || !crates.contains(target)) return this;
    final destination = target + direction;
    if (!floor.contains(destination) || crates.contains(destination)) {
      return this;
    }
    final moved = {...crates}
      ..remove(target)
      ..add(destination);
    return Freight._(
      floor,
      moved,
      sockets,
      removable,
      pushedFrom: target,
      pushedTo: destination,
      pushBeat: arrivalBeat,
    );
  }

  @override
  Iterable<(Point<int>, String)> landmarks(int beat) sync* {
    for (final socket in sockets) {
      yield (socket, crates.contains(socket) ? 'Parked crate' : 'Empty socket');
    }
    for (final crate in crates.where((cell) => !sockets.contains(cell))) {
      yield (crate, 'Freight crate');
    }
  }
}
