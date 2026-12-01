import 'package:beam_blips/levels.dart';
import 'package:beam_blips/rules.dart';
import 'package:beam_blips/sunday_ink_paint.dart';
import 'package:flutter_test/flutter_test.dart';

Run start(String row) => Run(
  Level({
    'id': 'blip',
    'title': 'Blip',
    'goal': 'Reach the well.',
    'par': 0,
    'rows': [row],
  }),
);

InkBlipPose pose(
  Run run,
  double fraction, {
  Run? previous,
  bool motion = true,
}) {
  return InkBlipPose.at(
    [run, if (!run.won && run.collision == null) run.advance()],
    [?previous],
    fraction,
    .25,
    motion: motion,
  );
}

void main() {
  test('a sweeper catches the ball on the contact sample within the beat', () {
    final run = Run(
      Level({
        'id': 'sweep',
        'title': 'Sweep',
        'goal': 'Reach the well.',
        'par': 0,
        'rows': ['>..E'],
        'sweep': [
          {
            'a': [0, 0],
            'b': [2, 0],
          },
        ],
      }),
    );
    final hit = run.advance();
    expect(hit.collision, Collision.sweeper);
    expect(hit.contact!.point, run.along(.25, false));
    expect(pose(run, .24).moment, InkBlipMoment.eject);
    expect(pose(run, .25).moment, InkBlipMoment.stunned);
    expect(pose(hit, 0, previous: run).moment, InkBlipMoment.stunned);
  });

  test('a trail hit leaves the stunned face on the occupied cell', () {
    final run =
        Run(
            Level({
              'id': 'trail',
              'title': 'Trail',
              'goal': 'Reach the well.',
              'par': 0,
              'rows': ['>o.E'],
              'tail': 2,
            }),
          )
          ..collected = {const Cell(1, 0)}
          ..body = [const Cell(1, 0)];
    final hit = run.advance();
    expect(hit.collision, Collision.trail);
    expect(hit.contact!.point, run.targetCell);
    expect(
      pose(hit, 0, previous: run, motion: false).moment,
      InkBlipMoment.stunned,
    );
  });

  test('launch yields to contact at the midpoint of a glass bounce', () {
    final run = start('>g.E');
    expect(pose(run, .15).moment, InkBlipMoment.eject);
    final contact = pose(run, .5);
    expect(contact.moment, InkBlipMoment.hit);
    expect(contact.amount, closeTo(1, .00001));
    expect(pose(run, .7).amount, lessThan(contact.amount));
    expect(pose(run, .9).moment, InkBlipMoment.rolling);
    expect(pose(run, .5, motion: false).moment, InkBlipMoment.rolling);
  });

  test(
    'mirror compresses along the incoming axis and pickup grins on arrival',
    () {
      final mirror = start('>/E');
      final turn = mirror.advance();
      expect(turn.direction, isNot(mirror.direction));
      final contact = pose(turn, 0, previous: mirror);
      expect(contact.moment, InkBlipMoment.hit);
      expect(contact.direction, mirror.direction);
      final bit = start('>o.E');
      expect(pose(bit, .95).moment, InkBlipMoment.rolling);
      final collected = bit.advance();
      expect(pose(collected, 0, previous: bit).moment, InkBlipMoment.pickup);
      expect(pose(collected, .8, previous: bit).moment, InkBlipMoment.rolling);
    },
  );

  test(
    'tunnel pose follows the transfer across beats and the exit uses its drop',
    () {
      final run = start('>T.TE');
      final far = run.advance();
      expect(pose(run, .85).amount, closeTo(1, .00001));
      expect(
        pose(run, 1).amount,
        closeTo(pose(far, 0, previous: run).amount, .00001),
      );
      expect(pose(far, .1, previous: run).moment, InkBlipMoment.tunnel);
      expect(pose(far, .3, previous: run).moment, InkBlipMoment.rolling);
      final won = far.advance();
      expect(pose(won, 0, previous: far).moment, InkBlipMoment.sink);
      expect(pose(won, 0, motion: false).moment, InkBlipMoment.rolling);
    },
  );
}
