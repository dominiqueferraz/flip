import 'package:beam_blips/levels.dart';
import 'package:beam_blips/rules.dart';
import 'package:beam_blips/sound_cues.dart';
import 'package:flutter_test/flutter_test.dart';

Level board(List<String> rows, {bool pickups = false}) => Level({
  'id': 'insane-fixture',
  'insane': true,
  'title': 'Fixture',
  'goal': 'Dock every ball.',
  'par': 0,
  'rows': rows,
  if (pickups) 'need': 'bits',
});

void main() {
  test('three docks launch together and park independently in any well', () {
    final level = board(['>E..', '>..E', '>..E']);
    expect(level.starts.map((dock) => dock.position), [
      const Cell(0, 0),
      const Cell(0, 1),
      const Cell(0, 2),
    ]);
    final start = Run(level);
    final first = start.advance();
    expect(first.balls.map((ball) => ball.docked), [true, false, false]);
    expect(start.balls.every((ball) => !ball.docked), isTrue);
    expect(first.won, isFalse);
    final second = first.advance();
    expect(first.ballAt(0, second, .5), const Cell(1, 0));
    final finish = second.advance();
    expect(finish.won, isTrue);
    expect(finish.starsAt(const Duration(days: 1)), 15);
  });

  test('wells accept multiple balls and crossing does not block movement', () {
    final sameWell = Run(board(['>E<'])).advance();
    expect(sameWell.won, isTrue);
    expect(sameWell.bounces, 0);
    final crossing = Run(board(['E><E'])).advance();
    expect(crossing.balls.map((ball) => ball.position), [
      const Cell(2, 0),
      const Cell(1, 0),
    ]);
    expect(crossing.advance().won, isTrue);
  });

  test('flipping once redirects every ball using the same mirror state', () {
    final start = Run(board(['>/.E', '....', '>/.E']));
    final forecast = start.advance();
    expect(
      forecast.balls.map((ball) => ball.direction),
      everyElement(const Cell(0, -1)),
    );
    start.flip();
    final flipped = start.advance();
    expect(
      flipped.balls.map((ball) => ball.direction),
      everyElement(const Cell(0, 1)),
    );
    expect(flipped.bounces, 0);
  });

  test('later balls sound mirror contacts, rebounds and docking', () {
    final start = Run(board(['>....E', '>/...E', '<E....']));
    final first = start.advance();
    expect(beatSounds(start, first), [SoundCue.bounce, SoundCue.mirror]);
    final second = first.advance();
    expect(beatSounds(first, second), [SoundCue.park]);
  });

  test('shared pickups open all wells on the same beat, in either order', () {
    for (final rows in [
      ['>E..', '>oE.'],
      ['>oE.', '>E..'],
    ]) {
      final start = Run(board(rows, pickups: true));
      expect(start.open, isFalse);
      final first = start.advance();
      expect(first.open, isTrue);
      expect(first.balls.where((ball) => ball.docked), hasLength(1));
      expect(first.advance().won, isTrue);
      expect(start.collected, isEmpty);
    }
    final overlap = Run(board(['>o<E'], pickups: true)).advance();
    expect(overlap.collected, hasLength(1));
    expect(overlap.bounces, 0);
  });

  test('each rebounding ball reverses halfway, and counts separately', () {
    final start = Run(board(['<E..', '.E>#']));
    final rebound = start.advance();
    expect(rebound.bounces, 2);
    expect(rebound.bounced, isTrue);
    expect(start.ballAt(0, rebound, .5).x, -.5);
    expect(start.ballAt(1, rebound, .5).x, 2.5);
    expect(start.ballAt(1, rebound, 1).x, 2);
    expect(rebound.balls[1].direction, const Cell(-1, 0));
    expect(rebound.advance().won, isTrue);
  });

  test('finish, no slowdown and no rebounds earn independent stars', () {
    for (final slowed in [false, true]) {
      for (final rebound in [false, true]) {
        var run = Run(board([rebound ? 'E.>#' : '>..E', '>..E']));
        if (slowed) run.markSlowdownUsed();
        run.flip(); // Tap count is independent of all three stars.
        expect(run.starsAt(Duration.zero), 0);
        for (var i = 0; i < 3; i++) {
          run = run.advance();
        }
        final expected = 1 | (slowed ? 0 : 2) | (rebound ? 0 : 4);
        expect(run.starsAt(Duration.zero), expected);
        expect(Run(run.level).usedSlowdown, isFalse);
      }
    }
  });
}
