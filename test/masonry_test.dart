import 'dart:math';

import 'package:beam_blips/mechanics/masonry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'opposite faces on one axis leave a brick intact; a cross hit breaks it',
    () {
      final fresh = Masonry({
        'rows': ['.M'],
      });
      const brick = Point(1, 0);
      final cracked = fresh.advance(
        const Point(0, 0),
        brick,
        const Point(1, 0),
        1,
        true,
      );
      expect(cracked.bricks[brick], BrickFace.needsVertical);
      final repeated = cracked.advance(
        const Point(2, 0),
        brick,
        const Point(-1, 0),
        2,
        true,
      );
      expect(repeated, same(cracked));
      final cleared = repeated.advance(
        const Point(1, 1),
        brick,
        const Point(0, -1),
        3,
        true,
      );
      expect(cleared.open, isTrue);
      expect(cleared.blocks(brick, 4), isFalse);
      expect(fresh.bricks[brick], BrickFace.fresh);
      expect(cracked.blocks(brick, 4), isTrue);
    },
  );
}
