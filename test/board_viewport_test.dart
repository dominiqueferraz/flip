import 'dart:math';
import 'dart:ui';

import 'package:beam_blips/board_viewport.dart';
import 'package:beam_blips/levels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Level course(int rows) => Level({
    'id': 'course',
    'title': 'Course',
    'goal': 'Reach the exit.',
    'par': 1,
    'rows': ['v.....', ...List.filled(rows - 2, '......'), '.....E'],
  });
  const size = Size(390, 650);

  test('short courses fill both axes and keep the camera at rest', () {
    final level = course(9);
    for (final focus in [level.start, level.exit!]) {
      final view = BoardViewport(size, level, focus);
      expect(view.cell * level.width, size.width);
      expect(
        view.cell * view.rowPitch * level.height,
        closeTo(size.height, .001),
      );
      expect(view.scroll, closeTo(0, .001));
    }
  });

  test('the tutorial fits a portrait tablet while deep courses can scroll', () {
    const tablet = Size(834, 1000);
    final short = course(9), long = course(13);
    final ready = BoardViewport(tablet, short, short.start);
    final end = BoardViewport(tablet, long, long.exit!);
    expect(ready.screenCenter(short.exit!).dy, lessThan(tablet.height));
    expect(ready.scroll, 0);
    expect(ready.cell * short.width, tablet.width);
    expect(end.scroll, greaterThan(0));
    expect(end.screenCenter(long.exit!).dy, lessThan(tablet.height));
  });

  test(
    'Zen uses the opening grid spacing through the last row of a deep board',
    () {
      final short = course(9), long = course(14);
      final original = BoardViewport(size, short, short.start);
      final later = BoardViewport(size, long, long.exit!, useOpeningGrid: true);
      expect(later.rowPitch, original.rowPitch);
      expect(later.cell, original.cell);
      expect(
        later.screenCenter(long.exit!).dy,
        closeTo(size.height - original.rowPitch * original.cell / 2, .001),
      );
    },
  );

  test('a deep course tracks the interpolated bead and stops at each end', () {
    final level = course(14);
    BoardViewport at(double y) => BoardViewport(size, level, Point(2.0, y));
    expect(at(0).scroll, 0);
    expect(at(4).scroll, 0);
    expect(at(6.25).screenCenter(const Point(2.0, 6.25)).dy, size.height / 2);
    expect(at(6.5).scroll - at(6.25).scroll, at(6.5).cell / 4);
    expect(at(13).scroll, level.height * 65 - size.height);
    expect(at(13).screenCenter(const Cell(5, 13)), const Offset(357.5, 617.5));
    expect(at(0).screenCenter(level.start), const Offset(32.5, 32.5));
  });
}
