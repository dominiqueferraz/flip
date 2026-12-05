import 'package:beam_blips/chapter_mechanic.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/mechanics/freight.dart';
import 'package:beam_blips/mechanics/masonry.dart';
import 'package:beam_blips/rules.dart';
import 'package:beam_blips/sound_cues.dart';
import 'package:flutter_test/flutter_test.dart';

Run board(String row, {ChapterMechanic Function(Json)? mechanic}) {
  final data = {
    'id': 'audio',
    'title': 'Audio',
    'goal': 'Reach the exit',
    'rows': [row],
    'par': 0,
  };
  return Run(
    Level(data, mechanic: mechanic?.call(data) ?? const ChapterMechanic()),
  );
}

void main() {
  test('a latch cues its new charge once and the exit when it opens', () {
    final before = board('>1E');
    final charged = before.advance(), cleared = charged.advance();
    expect(beatSounds(before, charged), [SoundCue.note4, SoundCue.wellOpen]);
    expect(beatSounds(charged, cleared), [SoundCue.clear]);
    charged.direction = const Cell(-1, 0);
    final left = charged.advance()..direction = const Cell(1, 0);
    expect(beatSounds(left, left.advance()), isEmpty);
  });

  test('a glass hit, cracked brick and parked crate have different cues', () {
    final glass = board('>gE');
    expect(beatSounds(glass, glass.advance()), [
      SoundCue.note8,
      SoundCue.wellOpen,
    ]);
    final brick = board('>ME', mechanic: Masonry.new);
    expect(beatSounds(brick, brick.advance()), [SoundCue.crack]);
    final crate = board('>CSE', mechanic: Freight.new);
    expect(beatSounds(crate, crate.advance()), [
      SoundCue.park,
      SoundCue.wellOpen,
    ]);
  });

  test('a spare coat is silent until it can be picked up', () {
    final level = Level({
      'id': 'coat',
      'title': 'Coat',
      'goal': 'Reach the exit',
      'rows': ['>...E'],
      'par': 0,
      'shields': [
        [1, 0],
        [2, 0],
      ],
      'needles': [
        [3, 0],
      ],
    });
    final start = Run(level),
        coated = start.advance(),
        spare = coated.advance();
    expect(beatSounds(start, coated), [SoundCue.note7]);
    expect(beatSounds(coated, spare), isEmpty);
    expect(beatSounds(spare, spare.advance()), [SoundCue.crack]);
  });
  test('a lethal beat suppresses other contact and reward sounds', () {
    final before = board('>oE');
    final after = before.advance()..collision = Collision.sweeper;
    expect(beatSounds(before, after), [SoundCue.collision]);
  });
}
