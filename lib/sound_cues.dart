import 'dart:math';
import 'dart:typed_data';

import 'mechanics/clockwork.dart';
import 'mechanics/fault_lines.dart';
import 'mechanics/freight.dart';
import 'mechanics/furnace.dart';
import 'mechanics/masonry.dart';
import 'mechanics/switchboard.dart';
import 'rules.dart';

enum _Wave { sine, triangle, saw }

class _Tone {
  const _Tone(
    this.note, {
    this.base = 220,
    this.wave = _Wave.sine,
    this.length = .5,
    this.volume = .16,
    this.delay = 0,
  });
  const _Tone.tick(int note)
    : this(note, wave: _Wave.triangle, length: .12, volume: .08);

  final int note;
  final double base, length, volume, delay;
  final _Wave wave;
}

// The starter's minor pentatonic scale, 8 ms attack and exponential release.
const _scale = [0, 3, 5, 7, 10, 12, 15, 17, 19, 22];

enum SoundCue {
  launch([_Tone.tick(2)]),
  flipOn([_Tone.tick(5)]),
  flipOff([_Tone.tick(3)]),
  mirror([_Tone.tick(1)]),
  swivel([_Tone.tick(6)]),
  bounce([_Tone(0, wave: _Wave.triangle, base: 150, length: .14, volume: .1)]),
  collision([_Tone(0, wave: _Wave.saw, base: 70, length: .3, volume: .1)]),
  note0([_Tone(0)]),
  note1([_Tone(1)]),
  note2([_Tone(2)]),
  note3([_Tone(3)]),
  note4([_Tone(4)]),
  note5([_Tone(5)]),
  note6([_Tone(6)]),
  note7([_Tone(7)]),
  note8([_Tone(8)]),
  note9([_Tone(9)]),
  clear([
    _Tone(3, length: .7, volume: .13),
    _Tone(5, length: .7, volume: .13, delay: .09),
    _Tone(7, length: .7, volume: .13, delay: .18),
    _Tone(8, length: .7, volume: .13, delay: .27),
  ]),
  slow([
    _Tone(5, length: .13, volume: .055),
    _Tone(2, delay: .07, length: .20, volume: .06),
  ]),
  wellOpen([
    _Tone(4, length: .22, volume: .07),
    _Tone(7, delay: .08, length: .32, volume: .085),
  ]),
  crack([_Tone(1, base: 120, wave: _Wave.saw, length: .08, volume: .1)]),
  crumble([
    _Tone(2, base: 120, wave: _Wave.saw, length: .1),
    _Tone(0, base: 90, delay: .07, length: .22),
  ]),
  seam([_Tone.tick(3), _Tone(7, delay: .035, length: .13, volume: .075)]),
  switchOn([_Tone.tick(1), _Tone(5, delay: .045, length: .16)]),
  switchOff([_Tone.tick(5), _Tone(1, delay: .045, length: .16)]),
  push([_Tone(1, base: 120, wave: _Wave.triangle, length: .19)]),
  park([
    _Tone(1, base: 120, wave: _Wave.triangle, length: .17),
    _Tone(5, delay: .08, length: .28),
  ]),
  ventWarning([
    _Tone(4, wave: _Wave.triangle, length: .11),
    _Tone(4, wave: _Wave.triangle, delay: .11, length: .11),
  ]),
  ventFire([_Tone(0, base: 100, wave: _Wave.saw, length: .21, volume: .075)]),
  clockTurn([
    _Tone(4, base: 150, wave: _Wave.triangle, length: .065, volume: .06),
  ]),
  clockHit([_Tone.tick(4), _Tone(8, delay: .035, length: .18, volume: .08)]);

  const SoundCue(this._tones);
  final List<_Tone> _tones;

  static const _notes = [
    note0,
    note1,
    note2,
    note3,
    note4,
    note5,
    note6,
    note7,
    note8,
    note9,
  ];
  static SoundCue note(int index) => _notes[index % _notes.length];

  /// Render once at startup. Overlapping notes, including the clear arpeggio,
  /// share a sample clock so timing does not depend on animations or timers.
  Uint8List renderWav() {
    const rate = 22050;
    final duration = _tones.map((t) => t.delay + t.length).reduce(max);
    final frames = (duration * rate).ceil();
    final samples = Float64List(frames);
    for (final tone in _tones) {
      final hz = tone.base * pow(2, _scale[tone.note] / 12);
      final start = (tone.delay * rate).round();
      final decay = log(.0005 / tone.volume) / (tone.length - .008);
      for (var i = 0; i < (tone.length * rate).floor(); i++) {
        final time = i / rate;
        final phase = time * hz;
        final wave = switch (tone.wave) {
          _Wave.sine => sin(2 * pi * phase),
          _Wave.triangle => 1 - 4 * ((phase + .25) % 1 - .5).abs(),
          _Wave.saw => 2 * ((phase + .5) % 1) - 1,
        };
        final envelope = time < .008 ? time / .008 : exp(decay * (time - .008));
        samples[start + i] += tone.volume * envelope * wave;
      }
    }
    const le = Endian.little;
    final wav = ByteData(44 + frames * 2)
      ..setUint32(0, 0x52494646) // RIFF
      ..setUint32(4, 36 + frames * 2, le)
      ..setUint32(8, 0x57415645) // WAVE
      ..setUint32(12, 0x666d7420) // fmt
      ..setUint32(16, 16, le)
      ..setUint16(20, 1, le) // PCM
      ..setUint16(22, 1, le) // mono
      ..setUint32(24, rate, le)
      ..setUint32(28, rate * 2, le)
      ..setUint16(32, 2, le)
      ..setUint16(34, 16, le)
      ..setUint32(36, 0x64617461) // data
      ..setUint32(40, frames * 2, le);
    for (var i = 0; i < frames; i++) {
      wav.setInt16(44 + i * 2, (samples[i] * 32767).round(), le);
    }
    return wav.buffer.asUint8List();
  }
}

/// Evaluate only the beat the player just reached. Forecasts use the same
/// rules as live play and must never emit audio.
Iterable<SoundCue> beatSounds(Run before, Run after) sync* {
  if (after.collision != null) {
    yield SoundCue.collision;
    return;
  }
  final level = after.level;
  if (level.insane) {
    if (after.balls.any((ball) => ball.bounced)) yield SoundCue.bounce;
    if (after.balls.any(
      (ball) =>
          !ball.bounced &&
          !ball.docked &&
          level.mirrors.containsKey(ball.position),
    )) {
      yield SoundCue.mirror;
    }
    if (after.collected.length > before.collected.length) {
      yield SoundCue.note(after.collected.length + 4);
    }
    if (after.won) {
      yield SoundCue.clear;
    } else if (after.balls.where((ball) => ball.docked).length >
        before.balls.where((ball) => ball.docked).length) {
      yield SoundCue.park;
    }
    return;
  }
  final target = before.targetCell;
  final state = after.mechanic;
  final masonry = state.piece<Masonry>();
  final freight = state.piece<Freight>();
  if (after.bounced) {
    if (after.broken.length != before.broken.length) {
      yield SoundCue.note8;
    } else if (masonry != null &&
        !identical(before.mechanic.piece<Masonry>(), masonry)) {
      yield masonry.bricks.containsKey(target)
          ? SoundCue.crack
          : SoundCue.crumble;
    } else if (freight != null && freight.pushBeat == after.beat) {
      yield freight.sockets.contains(freight.pushedTo)
          ? SoundCue.park
          : SoundCue.push;
    } else {
      yield SoundCue.bounce;
    }
  } else if (level.tunnels.containsKey(target) ||
      level.studio.passages.containsKey(target)) {
    yield SoundCue.note9;
  }
  if (level.amber.containsKey(after.position)) {
    yield SoundCue.swivel;
  } else if (!after.bounced && level.mirrors.containsKey(after.position)) {
    yield SoundCue.mirror;
  } else if (state.mirrorAt(after.position, after.beat) != null) {
    yield SoundCue.clockHit;
  }
  if (before.inverted != after.inverted) yield SoundCue.swivel;
  if (after.usedShields.length > before.usedShields.length) {
    yield SoundCue.note7;
  }
  if (before.shielded && !after.shielded) yield SoundCue.crack;
  if (before.collapsed.length != after.collapsed.length) yield SoundCue.crumble;
  if (!after.bounced &&
      level.studio.stamps[after.position]?.fires(after.beat) == true) {
    yield SoundCue.clockTurn;
  }
  if (before.violet != after.violet) yield SoundCue.note6;
  if (before.charges != after.charges) {
    final charged = after.charges.entries.firstWhere(
      (entry) => before.charges[entry.key] != entry.value,
    );
    yield SoundCue.note(charged.value + 3);
  }
  if (before.collected.length != after.collected.length) {
    yield SoundCue.note(after.collected.length + 4);
  }
  if (!identical(
    state.piece<FaultLines>(),
    before.mechanic.piece<FaultLines>(),
  )) {
    yield SoundCue.seam;
  }
  final relay = state.piece<Switchboard>();
  if (relay != null &&
      !identical(relay, before.mechanic.piece<Switchboard>())) {
    yield relay.switched ? SoundCue.switchOn : SoundCue.switchOff;
  }
  // Only cue timed hardware on the approaching square.
  final ahead = after.targetCell;
  final clock = state.piece<Clockwork>()?.clocks[ahead];
  if (clock != null &&
      clock.backslash(before.beat) != clock.backslash(after.beat)) {
    yield SoundCue.clockTurn;
  }
  final vent = state.piece<Furnace>()?.vents[ahead];
  if (vent != null && vent.warns(after.beat)) yield SoundCue.ventWarning;
  if (vent != null && vent.fires(after.beat) && !vent.fires(before.beat)) {
    yield SoundCue.ventFire;
  }
  if (after.won) {
    yield SoundCue.clear;
  } else if (level.exit != null && !before.open && after.open) {
    yield SoundCue.wellOpen;
  }
}
