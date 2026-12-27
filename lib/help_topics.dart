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

  void movingObstacles() {
    final rows = ['>....E', '......', if (current.insane) '>....E'];
    final retry = current.timed
        ? 'A hit restarts the clock.'
        : 'One hit resets all routes.';
    add(
      'Obstacles',
      'Timed gates',
      'Pass when the ${ink ? "bars drop" : "posts are low"}. A closed gate sends the $ball back. '
          '${current.timed ? "The clock keeps running." : "This counts as a rebound for the whole team."}',
      rows,
      pieces: {
        'gates': [
          {'x': 3, 'y': 0, 'n': 4, 'open': 2, 'ph': 0},
        ],
      },
    );
    add(
      'Obstacles',
      'Sweepers',
      'Watch the moving diamond. Cross its track when the way is clear. $retry',
      rows,
      pieces: {
        'sweep': [
          {
            'a': [3, 0],
            'b': [3, rows.length - 1],
            'ph': 0,
          },
        ],
      },
    );
    add(
      'Obstacles',
      ink ? 'Pulsed beams' : 'Ink strokes',
      'A dashed line turns solid next beat. Keep the $ball off the entire line while it is solid. $retry',
      rows,
      pieces: {
        'beams': [
          {
            'a': [3, 0],
            'b': [3, rows.length - 1],
            'period': 4,
            'phase': 2,
          },
        ],
      },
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
      'Launch Classic 1 to unlock Time. Tap through lessons before the clock starts. Any finish advances.\n\n'
          'At Normal, earn three stars within 10s, two within 12s or one within 15s. Stars carry over between runs.',
      turn,
    );
    add(
      'Time',
      'What counts as time?',
      'The stopwatch shows active time at either pace. Holding keeps the same pace. Pauses and time in the background are excluded.',
      ['>....E'],
    );
    add(
      'Time',
      'Double speed',
      'Tap 2× to restart at twice the pace. Finish in ${timedDoublePaceLimit.inSeconds}s or less at 2× to earn the fourth star. Tap 2× again to return to Normal and race for the time stars.',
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
      'Steer around the $spikes. Touching them resets the clock and launches a new run automatically.',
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
    movingObstacles();
    return topics;
  }

  if (current.insane) {
    const pair = ['>....E', '>....E'];
    add(
      'Challenge',
      'Bring every $ball home',
      'Every $ball starts together, and each turn steers all their routes. Paths can cross, and any $ball can use any open exit. A docked $ball stays there.',
      pair,
    );
    add(
      'Challenge',
      'Challenge stars',
      'Dock every $ball. Earn stars for no slowdown, no rebounds and finishing within par. On boards with a bonus pickup, any $ball can collect it for a fifth star. Stars carry over between clears.',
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
      'Shared slowdown',
      'Slowdown affects every moving $ball at once. In Challenge they move at 12% of the selected speed. Finish at full pace to earn the no-slowdown star.',
      pair,
    );
    add(
      'Pickups',
      'Open every exit',
      'Any $ball can collect a pickup. When the exits start closed, gather every diamond to open them. When they start open, the pickup is an optional star.',
      ['>..o.E', '>...oE'],
      pieces: {'need': 'bits'},
    );
    movingObstacles();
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
    'Every clear unlocks the next board. From board 4, earn two route stars and par. Tap the stars to check your targets. Meet each target in one clear. Stars carry over between runs.',
    ['>..o.E'],
    chapter: 'flip',
  );
  add(
    'Mirrors',
    'Linked mirrors',
    'A mirror turns the $ball through a right angle. Tap before arrival to change the direction of every linked mirror. Each turn on a linked mirror counts as a hit, including turns on a rebound.',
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
    'The first hit breaks a pane and reverses the $ball. Clear all panes to open the well or finish a glass-only board. Breaking glass is free. For “Break all glass”, only bounces before the last break count.',
    ['.....E', '>...g.'],
    chapter: 'glass',
  );
  add(
    'Pickups',
    'Pickups and latches',
    'Collect a pickup by passing through it. Each pass through a numbered latch fills one mark. Fill every latch and collect any required pickups to open the well. Extra passes through a full latch still count toward a pass limit.',
    ['>.o.2E'],
    chapter: 'flip',
    pieces: {'need': 'bits'},
  );
  add(
    'Pickups',
    'Numbered pickups',
    ink
        ? 'Take every yellow burst to light up the next group. Loop back for the circles when they turn yellow. Finish all groups to open the well. Some stars ask for all plain pickups before your first 1, or no bounces from your first number to your last.'
        : 'Gather the circled numbers. When the next group gains its circles, guide the bead back to collect it. Finish all groups to open the well. Some stars ask for all plain pickups before your first 1, or no bounces from your first number to your last.',
    ['>②.①.E', '.....o'],
    chapter: 'flip',
  );
  add(
    'Pickups',
    'Numbered colors',
    ink
        ? 'Match the blip to the burst color. Round numbers wait their turn. Only unnumbered pickups count toward the color stars.'
        : 'Match the bead to the wash behind each number. Gather only those with a brush circle. Unnumbered pickups earn the color stars.',
    ['>b①a②E'],
    chapter: 'color',
    pieces: {
      'numberedTints': ['violet', 'ivory'],
    },
  );
  add(
    'Pickups',
    'Tint rings and bars',
    'The $ball starts ivory. A ring sets its color. Matching bars let it through, and other bars send it back. Match violet diamonds and ivory dots to collect them. Some boards award one star per color.',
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
    'Cross an open edge to appear on the opposite side. Only plain pickups lengthen your trail. Crossing your own trail restarts the level.',
    ['>o...E', '......'],
    chapter: 'trail',
    pieces: {'wrap': true, 'tail': 2},
    beat: 3,
  );
  add(
    'Hazards',
    'Gates and sweepers',
    'Cross a gate on an open beat. A closed gate sends the $ball back. A sweeper moves along its track. Touching it restarts the level. To pass beside it, end a beat one square away in the same row or column.',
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
        ? 'Cover every socket to open the exit. Count all bounces through the final push, including pushes.'
        : 'Cover every leaf print to open the well. Count all bounces through the final push, including pushes.',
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
    extra: 'Beside a tip means one square away in its row or column. Each beat there counts, even during a rebound.',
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
