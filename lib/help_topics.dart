import 'art.dart';
import 'catalog.dart';
import 'levels.dart';

/// Each example is an independent, miniature board using the gameplay rules.
class HelpTopic {
  const HelpTopic(
    this.tab,
    this.title,
    this.text,
    this.art,
    this.example,
    this.beat,
  );
  final String tab, title, text;
  final SceneArt art;
  final Level example;
  final int beat;
}

List<HelpTopic> helpTopics(
  SceneArt art,
  Level current,
  List<Chapter> chapters,
) {
  final topics = <HelpTopic>[];
  final ink = art.parade;
  final ball = ink ? 'blip' : 'bead';
  final mirrors = ink ? 'paddles' : 'mirrors';
  void add(
    String tab,
    String title,
    String text,
    List<String> rows, {
    String? chapter,
    Json pieces = const {},
    int beat = 1,
  }) {
    final scene = chapter == null ? art : SceneArt(art.style, chapter);
    final board = <String, dynamic>{
      'id': 'help-$title',
      'title': title,
      'goal': '',
      'par': 0,
      'rows': rows,
      'insane': current.insane,
      ...pieces,
    };
    topics.add(
      HelpTopic(
        tab,
        title,
        text,
        scene,
        Level(
          board,
          timed: current.timed,
          mechanic: chapterMechanicForBoard(scene.chapter, board),
        ),
        beat,
      ),
    );
  }

  const turn = ['.....E', '>..../'];
  if (current.timed) {
    final obstacles = art.setting?.timedObstacles;
    final block = obstacles?.block ?? 'block';
    final spikes = obstacles?.spikes ?? 'spikes';
    add(
      'Time',
      'Race the clock',
      'Tap to launch. The clock runs until you reach the exit. A clear always opens the next level, even after 15 seconds.\n\n'
          '10 seconds or less earns three stars, 12 earns two, and 15 earns one. You keep your stars on slower clears.',
      turn,
    );
    add(
      'Time',
      'What counts as time?',
      'Pauses, tutorial waits and time in the background are excluded. The speed in Settings changes how quickly the $ball moves. Holding during a run keeps that speed.',
      ['>....E'],
    );
    add(
      'Steering',
      'Turn before arrival',
      'Tap while the $ball is moving to flip all linked $mirrors. The angle at the instant of arrival decides which way it turns.',
      turn,
    );
    add(
      'Obstacles',
      'Rebound blocks',
      'A $block or board edge sends the $ball back the way it came. Each rebound costs a beat on the clock.',
      ['.....E', '>...#.'],
    );
    add(
      'Obstacles',
      'Spikes',
      'Steer around the $spikes. Touching them restarts the level and resets the clock.',
      ['....E.', '>.....'],
      pieces: {
        'needles': [
          [4, 1],
        ],
      },
    );
    add(
      'Obstacles',
      'Glass',
      'A pane breaks on the first hit and sends the $ball back. Break all the glass to open the exit.',
      ['.....E', '>...g.'],
    );
    return topics;
  }

  if (current.insane) {
    const pair = ['>....E', '>....E'];
    add(
      'Challenge',
      'Bring every $ball home',
      'One tap launches every $ball together. Each later tap flips all the linked $mirrors. Paths can cross, and any $ball can use any open exit. A docked $ball stays there.',
      pair,
    );
    add(
      'Challenge',
      'Earn three stars',
      'Dock them all for the first star. Finish without hold slowdown for another. Avoid every wall and edge rebound for the third. You can earn the stars on separate clears.',
      ['>...#E', '>....E'],
    );
    add(
      'Steering',
      'One tap controls every route',
      'Follow the dot, stripe and chevron to tell the balls apart. Watch which one reaches a turn first. A later arrival may need the opposite angle.',
      ['>.../E', '>../.E', '>./..E'],
    );
    add(
      'Steering',
      'Hold to slow down',
      'Press during a run to flip the $mirrors. Keep holding to slow all moving balls to 12% of the selected speed. Release to return to that speed.',
      pair,
    );
    add(
      'Pickups',
      'Open every exit',
      'Any $ball can collect a diamond. When a board has diamonds, collect them all to open its exits for everyone.',
      ['>..o.E', '>...oE'],
      pieces: {'need': 'bits'},
    );
    return topics;
  }

  add(
    'Basics',
    'Launch and steer',
    'Tap the board to launch the $ball. Tap again to flip every linked mirror. Before launch, hold to view the artwork. While moving, hold to slow down.',
    turn,
    chapter: 'flip',
  );
  add(
    'Basics',
    'Earn stars',
    'Complete the objective for one star. Meet the route challenge for another, and finish within the tap target for the third. During play, tap the stars to pause and see the targets.',
    ['>..o.E'],
    chapter: 'flip',
  );
  add(
    'Mirrors',
    'Linked mirrors',
    'A mirror turns the $ball through a right angle. Tap before arrival to change the direction of every linked mirror.',
    turn,
    chapter: 'flip',
  );
  add(
    'Mirrors',
    'Amber mirrors',
    'An amber mirror turns the $ball, then flips itself. Only a hit changes its angle.',
    ['.....E', '>....p'],
    chapter: 'swivel',
  );
  add(
    'Barriers',
    'Walls and edges',
    'The $ball rebounds on the same square and heads back the way it came. A mirror on that square can turn it again.',
    ['.....E', '>...#.'],
    chapter: 'flip',
  );
  add(
    'Barriers',
    'Glass',
    'The first hit breaks a pane and reverses the $ball. Clear all panes to open the well or finish a glass-only board.',
    ['.....E', '>...g.'],
    chapter: 'glass',
  );
  add(
    'Pickups',
    'Pickups and latches',
    'Collect a pickup by passing through it. Each pass through a numbered latch fills one mark. Fill every latch and collect any required pickups to open the well.',
    ['>.o.2E'],
    chapter: 'flip',
    pieces: {'need': 'bits'},
  );
  add(
    'Pickups',
    'Tint rings and bars',
    'A ring changes the $ball to ivory or violet. Matching bars let it through, and other bars send it back. Match violet diamonds and ivory dots to collect them.',
    ['>b.VBE', '..aIA.'],
    chapter: 'color',
  );
  add(
    'Routes',
    'Tunnels',
    'Enter either mouth to emerge from its partner on the same beat, travelling in the same direction.',
    ['>..T..', '..T..E'],
    chapter: 'flip',
  );
  add(
    'Routes',
    'Wrapping and trails',
    'Cross an open edge to appear on the opposite side. Pickups lengthen your trail. Crossing your own trail restarts the level.',
    ['>o...E', '......'],
    chapter: 'trail',
    pieces: {'wrap': true, 'tail': 2},
    beat: 3,
  );
  add(
    'Hazards',
    'Gates and sweepers',
    'Cross a gate on an open beat. A closed gate sends the $ball back. A sweeper moves along its track. Touching it restarts the level.',
    ['>....E', '......'],
    chapter: 'traffic',
    pieces: {
      'gates': [
        {'x': 3, 'y': 0, 'n': 4, 'open': 2, 'ph': 0},
      ],
      'sweep': [
        {
          'a': [1, 1],
          'b': [4, 1],
          'ph': 0,
        },
      ],
    },
  );

  // Use the edition's authored chapter lesson beside its actual pieces.
  void chapterTopic(
    String id,
    String tab,
    String title,
    List<String> rows, {
    Json pieces = const {},
    String extra = '',
  }) {
    final group = chapters.where((c) => c.id == id).firstOrNull;
    if (group == null) return;
    final guide = ink ? group.guide : group.zenGuide;
    add(
      tab,
      title,
      extra.isEmpty ? guide : '$guide $extra',
      rows,
      chapter: id,
      pieces: pieces,
    );
  }

  chapterTopic(
    'clockwork',
    'Mirrors',
    ink ? 'Clock mirrors' : 'Ginkgo mirrors',
    ['.....E', '>....c'],
    pieces: {
      'clocks': {
        'c': {'every': 3, 'phase': 0},
      },
    },
  );
  chapterTopic('masonry', 'Barriers', ink ? 'Bricks' : 'Frosted fruit', [
    '.....E',
    '>...M.',
  ], extra: 'One horizontal hit and one vertical hit clear the piece.');
  chapterTopic(
    'fault_lines',
    'Barriers',
    ink ? 'Seams' : 'Kelp',
    ['.....E', '>.....'],
    pieces: {
      'seams': [
        [
          [3, 1],
          [4, 1],
          [5, 1],
        ],
      ],
    },
  );
  chapterTopic('switchboard', 'Barriers', ink ? 'Switches' : 'Ripple pools', [
    '>..!.X',
    '...Y.E',
  ]);
  chapterTopic(
    'freight',
    'Pickups',
    ink ? 'Crates and sockets' : 'Seeds and prints',
    ['.....E', '>..CS.'],
    extra: ink
        ? 'Cover every socket to open the exit.'
        : 'Cover every leaf print to open the well.',
  );
  chapterTopic(
    'passage',
    'Routes',
    ink ? 'Hatches and ice' : 'Folds and paper',
    ['>.....', '.....E'],
    pieces: {
      'passages': [
        {
          'in': [2, 0],
          'out': [2, 1],
        },
      ],
      'paper': [
        [3, 1],
      ],
    },
  );
  chapterTopic(
    'gravity',
    'Routes',
    ink ? 'Gravity shafts' : 'Stone arrows',
    ['>.....', '.....E'],
    pieces: {
      'rings': [
        [2, 0],
      ],
      'shafts': [
        [4, 0],
      ],
    },
  );
  chapterTopic(
    'stamp',
    'Routes',
    ink ? 'Timed nozzles' : 'Timed stamps',
    ['>.....', '.....E'],
    pieces: {
      'stamps': [
        {'x': 3, 'y': 0, 'dir': 'S', 'period': 4, 'phase': 2},
      ],
    },
  );
  chapterTopic(
    'furnace',
    'Hazards',
    ink ? 'Firing vents' : 'Night poppies',
    ['.....E', '>.....'],
    pieces: {
      'vents': [
        {'x': 4, 'y': 1, 'period': 4, 'phase': 1},
      ],
    },
  );
  chapterTopic(
    'needles',
    'Hazards',
    ink ? 'Crystals' : 'Needles',
    ['.....E', '>.....'],
    pieces: {
      'needles': [
        [3, 1],
      ],
    },
  );
  chapterTopic(
    'pulse',
    'Hazards',
    ink ? 'Pulsed beams' : 'Ink strokes',
    ['.....E', '>.....'],
    pieces: {
      'beams': [
        {
          'a': [3, 0],
          'b': [3, 1],
          'period': 4,
          'phase': 2,
        },
      ],
    },
  );
  chapterTopic(
    'shield',
    'Hazards',
    ink ? 'Shield capsules' : 'Lacquer coats',
    ['.....E', '>.....'],
    pieces: {
      'shields': [
        [2, 1],
      ],
      'needles': [
        [4, 1],
      ],
    },
  );
  return topics;
}
