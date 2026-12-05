import 'package:beam_blips/chapter_mechanic.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/mechanics/freight.dart';
import 'package:beam_blips/mechanics/furnace.dart';
import 'package:beam_blips/mechanics/masonry.dart';
import 'package:beam_blips/rules.dart';
import 'package:beam_blips/mechanics/switchboard.dart';
import 'package:flutter_test/flutter_test.dart';

Json board(List<String> rows, Json pieces) => {
  'id': 'studio-test',
  'title': 'Test',
  'goal': 'Reach the exit.',
  'par': 0,
  'rows': rows,
  ...pieces,
};

void main() {
  const east = Cell(1, 0),
      west = Cell(-1, 0),
      north = Cell(0, -1),
      south = Cell(0, 1);

  test(
    'each coat absorbs one puncture and a protected pickup stays on the board',
    () {
      final level = Level(
        board(
          ['>.....E'],
          {
            'shields': [
              [1, 0],
              [2, 0],
            ],
            'needles': [
              [3, 0],
              [4, 0],
            ],
          },
        ),
      );
      final first = Run(level).advance();
      final second = first.advance();
      final pierced = second.advance();
      expect(first.shielded, isTrue);
      expect(second.usedShields, {const Cell(1, 0)});
      expect(pierced.shielded, isFalse);
      expect(pierced.collision, isNull);
      expect(pierced.advance().collision, Collision.puncture);
      expect(second.advance().usedShields, second.usedShields);
      pierced.direction = west;
      final recoated = pierced.advance();
      expect(recoated.shielded, isTrue);
      expect(recoated.usedShields, {const Cell(1, 0), const Cell(2, 0)});
      expect(Run(level).usedShields, isEmpty);
    },
  );

  test('a live beam hits its entire segment on the arrival beat, including rebounds', () {
    final level = Level(
      board(
        ['>..#E'],
        {
          'beams': [
            {
              'a': [1, 0],
              'b': [2, 0],
              'period': 3,
              'phase': 0,
            },
          ],
          'shields': [
            [1, 0],
          ],
        },
      ),
    );
    final beam = level.studio.beams.single;
    expect(beam.fires(0), isTrue);
    expect(beam.warns(1), isFalse);
    expect(beam.warns(2), isTrue);
    expect(beam.cells.toList(), [const Cell(1, 0), const Cell(2, 0)]);
    final run = Run(level).advance().advance();
    expect(run.collision, isNull);
    final hit = run.advance();
    expect(hit.bounced, isTrue);
    expect(hit.shielded, isTrue);
    expect(hit.collision, Collision.beam);
    expect(hit.contact?.point, const Cell(2, 0));
    for (final cell in beam.cells) {
      expect(
        (Run(level)
              ..position = cell - east
              ..beat = 2)
            .advance()
            .collision,
        Collision.beam,
      );
    }
  });

  test('an inlet transfers once, keeping its heading; outlet crossings are ordinary', () {
    final level = Level(
      board(
        ['>...o.E'],
        {
          'passages': [
            {
              'in': [1, 0],
              'out': [4, 0],
            },
          ],
          'beams': [
            {
              'a': [1, 0],
              'b': [2, 0],
              'period': 2,
              'phase': 1,
            },
          ],
        },
      ),
    );
    final run = Run(level);
    final transfer = run.advance();
    expect(transfer.position, const Cell(4, 0));
    expect(transfer.direction, east);
    expect(transfer.beat, 1);
    expect(transfer.collected, {const Cell(4, 0)});
    expect(transfer.collision, isNull);
    expect(run.lightAt(transfer, .5).x, .5);
    expect(run.lightAt(transfer, .95).x, 4);
    final reverse = transfer.advance()..direction = west;
    expect(reverse.advance().position, const Cell(4, 0));
    expect(reverse.advance().advance().position, const Cell(3, 0));
    final outletBeam = Level(
      board(
        ['>....E'],
        {
          'passages': [
            {
              'in': [1, 0],
              'out': [3, 0],
            },
          ],
          'beams': [
            {
              'a': [3, 0],
              'b': [3, 0],
              'period': 1,
            },
          ],
        },
      ),
    );
    expect(Run(outletBeam).advance().collision, Collision.beam);
  });

  test('a passage outlet operates an old floor switch on the same beat', () {
    final data = board(
      ['>..!XE'],
      {
        'passages': [
          {
            'in': [1, 0],
            'out': [3, 0],
          },
        ],
        'vents': [
          {'x': 5, 'y': 0, 'period': 5},
        ],
      },
    );
    final switches = Switchboard(data);
    final level = Level(
      data,
      mechanic: MixedMechanic([switches, Furnace(data)]),
    );
    final atOutlet = Run(level).advance();
    expect(atOutlet.mechanic.piece<Switchboard>()!.switched, isTrue);
    expect(atOutlet.advance().position, const Cell(4, 0));
    expect(switches.switched, isFalse);
  });

  test('new tiles work at either end of a returning two-way tunnel', () {
    final level = Level(
      board(
        ['>T.T.E'],
        {
          'paper': [
            [1, 0],
          ],
          'shields': [
            [3, 0],
          ],
        },
      ),
    );
    final arrival = Run(level).advance();
    expect(arrival.position, const Cell(3, 0));
    expect(arrival.direction, east);
    expect(arrival.shielded, isTrue);
    expect(arrival.collapsed, {const Cell(1, 0)});
    final reverse = arrival.advance()..direction = west;
    final intoGap = reverse.advance();
    expect(intoGap.collision, Collision.gap);
    expect(intoGap.shielded, isTrue);
  });

  test('ring entries reverse every shaft, rebounds stay on the ring and retry starts down', () {
    final level = Level(
      board(
        ['...E', '>...', '....'],
        {
          'rings': [
            [1, 1],
          ],
          'shafts': [
            [2, 1],
            [3, 2],
          ],
        },
      ),
    );
    final start = Run(level);
    final ring = start.advance();
    expect(ring.inverted, isTrue);
    final shaft = ring.advance();
    expect(shaft.direction, north);
    expect(
      (Run(level)..position = const Cell(1, 1)).advance().direction,
      south,
    );
    final other =
        (ring.advance()
              ..position = const Cell(2, 2)
              ..direction = east)
            .advance();
    expect(other.direction, north);
    final again = (shaft..direction = west).advance();
    expect(again.inverted, isFalse);
    expect(start.inverted, isFalse);
    final wall = Level(
      board(
        ['>.#E'],
        {
          'rings': [
            [1, 0],
          ],
        },
      ),
    );
    final bounced = Run(wall).advance().advance();
    expect(bounced.bounced, isTrue);
    expect(bounced.inverted, isTrue);
  });

  test('paper survives rebounds and collapses only when left, including via a passage', () {
    final level = Level(
      board(
        ['>.#E'],
        {
          'paper': [
            [1, 0],
          ],
          'shields': [
            [1, 0],
          ],
        },
      ),
    );
    final onPaper = Run(level).advance();
    final bounced = onPaper.advance();
    expect(bounced.collapsed, isEmpty);
    final away = bounced.advance();
    expect(away.collapsed, {const Cell(1, 0)});
    expect(away.shielded, isTrue);
    expect(away.advance().advance().collision, Collision.gap);
    expect(onPaper.collapsed, isEmpty);
    expect(Run(level).collapsed, isEmpty);
    final portal = Level(
      board(
        ['>....E'],
        {
          'paper': [
            [1, 0],
          ],
          'passages': [
            {
              'in': [2, 0],
              'out': [4, 0],
            },
          ],
        },
      ),
    );
    expect(Run(portal).advance().advance().collapsed, {const Cell(1, 0)});
  });

  test('stamp turns on active arrival only; the departure beat and rebounds cannot trigger it', () {
    final level = Level(
      board(
        ['>.#E'],
        {
          'stamps': [
            {'x': 1, 'y': 0, 'dir': 'S', 'period': 3, 'phase': 1},
          ],
        },
      ),
    );
    final quiet = Run(level).advance();
    expect(quiet.direction, east);
    final bounced = quiet.advance();
    expect(bounced.direction, west);
    expect(bounced.bounced, isTrue);
    final active = (Run(level)..beat = 1).advance();
    expect(active.direction, south);
  });

  test('multiple returning objectives see the same beat and fixed artwork blocks cargo', () {
    final data = board(
      ['>CSM.E'],
      {
        'vents': [
          {'x': 5, 'y': 0, 'period': 4},
        ],
      },
    );
    final mech = MixedMechanic([Freight(data), Masonry(data), Furnace(data)]);
    final moved = Run(Level(data, mechanic: mech)).advance();
    expect(moved.mechanic.piece<Freight>()!.open, isTrue);
    expect(moved.open, isFalse);
    expect(mech.piece<Freight>()!.open, isFalse);
    final againstBrick =
        (moved
              ..position = const Cell(1, 0)
              ..direction = east)
            .advance();
    expect(againstBrick.mechanic.piece<Freight>()!.crates, {const Cell(2, 0)});
    final fixed = board(
      ['>C.SE'],
      {
        'passages': [
          {
            'in': [2, 0],
            'out': [4, 0],
          },
        ],
      },
    );
    expect(
      Run(Level(fixed, mechanic: Freight(fixed)))
          .advance()
          .mechanic
          .piece<Freight>()!
          .crates,
      {const Cell(1, 0)},
    );
  });
}
