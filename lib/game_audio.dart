import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'art.dart' show PlayStyle;
import 'sound_cues.dart';

enum MusicTrack {
  meadowAfterRain('zen-meadow-after-rain'),
  shortFuse('sunday-ink-short-fuse'),
  windowLight('zen-window-light'),
  underTonnage('sunday-ink-under-tonnage'),
  bentGrass('zen-bent-grass'),
  redlineProof('sunday-ink-redline-proof'),
  milesBetweenWords('zen-miles-between-words'),
  noShoulder('sunday-ink-no-shoulder'),
  amberOrbit('zen-amber-orbit'),
  ratchetTeeth('sunday-ink-ratchet-teeth'),
  blueDistance('zen-blue-distance'),
  hotPursuit('sunday-ink-hot-pursuit'),
  persimmonLight('zen-persimmon-light'),
  breachBeat('sunday-ink-breach-beat'),
  betweenTheFronds('zen-between-the-fronds'),
  phaseSlip('sunday-ink-phase-slip-club-edit'),
  hollowStems('zen-hollow-stems'),
  crossedCalls('sunday-ink-crossed-calls'),
  oneWingTurning('zen-one-wing-turning'),
  palletJack('sunday-ink-pallet-jack'),
  thumbprint('zen-thumbprint'),
  handleFirst('sunday-ink-handle-first'),
  theLongAfternoon('zen-the-long-afternoon'),
  escapeVelocity('sunday-ink-escape-velocity'),
  shadowOnBronze('zen-shadow-on-bronze'),
  betweenDrops('zen-between-drops'),
  grainByGrain('zen-grain-by-grain'),
  asTheWaxFalls('zen-as-the-wax-falls'),
  aThreadOfSmoke('zen-a-thread-of-smoke'),
  theCedarWeight('zen-the-cedar-weight'),
  falseStartCircuit('sunday-ink-false-start-circuit'),
  lastTrainOnWax('sunday-ink-last-train-on-wax'),
  faultHammer('sunday-ink-fault-hammer'),
  safelightVoltage('sunday-ink-safelight-voltage'),
  signalAcrossMidnight('sunday-ink-signal-across-midnight'),
  killTheHeadline('sunday-ink-kill-the-headline'),
  lightThroughLace('zen-light-through-lace'),
  chargeSign('sunday-ink-charge-sign'),
  attheLimb('zen-at-the-limb'),
  oneMoreTurn('sunday-ink-one-more-turn'),
  twoTails('zen-two-tails'),
  scatterPlot('sunday-ink-scatter-plot'),
  aLineofBlue('zen-a-line-of-blue'),
  ringofLight('sunday-ink-ring-of-light'),
  armsofViolet('zen-arms-of-violet'),
  acrosstheArray('sunday-ink-across-the-array'),
  lastLightAround('zen-last-light-around'),
  insidetheBarrel('sunday-ink-inside-the-barrel');

  const MusicTrack(this.file);
  final String file;

  static MusicTrack? forBoard(String chapter, PlayStyle style) =>
      switch ((chapter, style)) {
        ('flip', PlayStyle.zen) => meadowAfterRain,
        ('flip', PlayStyle.pocket) => shortFuse,
        ('glass', PlayStyle.zen) => windowLight,
        ('glass', PlayStyle.pocket) => underTonnage,
        ('color' || 'shield', PlayStyle.zen) => bentGrass,
        ('color' || 'shield', PlayStyle.pocket) => redlineProof,
        ('traffic' || 'pulse', PlayStyle.zen) => milesBetweenWords,
        ('traffic' || 'pulse', PlayStyle.pocket) => noShoulder,
        ('swivel' || 'gravity', PlayStyle.zen) => amberOrbit,
        ('swivel' || 'gravity', PlayStyle.pocket) => ratchetTeeth,
        ('trail' || 'passage', PlayStyle.zen) => blueDistance,
        ('trail' || 'passage', PlayStyle.pocket) => hotPursuit,
        ('masonry', PlayStyle.zen) => persimmonLight,
        ('masonry', PlayStyle.pocket) => breachBeat,
        ('fault_lines' || 'needles', PlayStyle.zen) => betweenTheFronds,
        ('fault_lines' || 'needles', PlayStyle.pocket) => phaseSlip,
        ('switchboard', PlayStyle.zen) => hollowStems,
        ('switchboard', PlayStyle.pocket) => crossedCalls,
        ('freight', PlayStyle.zen) => oneWingTurning,
        ('freight', PlayStyle.pocket) => palletJack,
        ('furnace', PlayStyle.zen) => thumbprint,
        ('furnace', PlayStyle.pocket) => handleFirst,
        ('clockwork' || 'stamp', PlayStyle.zen) => theLongAfternoon,
        ('clockwork' || 'stamp', PlayStyle.pocket) => escapeVelocity,
        ('timed-stones', PlayStyle.zen) => shadowOnBronze,
        ('timed-terrace', PlayStyle.zen) => betweenDrops,
        ('timed-pond', PlayStyle.zen) => grainByGrain,
        ('timed-channels', PlayStyle.zen) => asTheWaxFalls,
        ('timed-crossing', PlayStyle.zen) => aThreadOfSmoke,
        ('timed-daybreak', PlayStyle.zen) => theCedarWeight,
        ('timed-stones', PlayStyle.pocket) => falseStartCircuit,
        ('timed-terrace', PlayStyle.pocket) => lastTrainOnWax,
        ('timed-pond', PlayStyle.pocket) => faultHammer,
        ('timed-channels', PlayStyle.pocket) => safelightVoltage,
        ('timed-crossing', PlayStyle.pocket) => signalAcrossMidnight,
        ('timed-daybreak', PlayStyle.pocket) => killTheHeadline,
        ('insane-1', PlayStyle.zen) => lightThroughLace,
        ('insane-1', PlayStyle.pocket) => chargeSign,
        ('insane-2', PlayStyle.zen) => attheLimb,
        ('insane-2', PlayStyle.pocket) => oneMoreTurn,
        ('insane-3', PlayStyle.zen) => twoTails,
        ('insane-3', PlayStyle.pocket) => scatterPlot,
        ('insane-4', PlayStyle.zen) => aLineofBlue,
        ('insane-4', PlayStyle.pocket) => ringofLight,
        ('insane-5', PlayStyle.zen) => armsofViolet,
        ('insane-5', PlayStyle.pocket) => acrosstheArray,
        ('insane-6', PlayStyle.zen) => lastLightAround,
        ('insane-6', PlayStyle.pocket) => insidetheBarrel,
        _ => null,
      };
}

class GameAudio {
  GameAudio._(this._sources);

  final Map<SoundCue, AudioSource> _sources;
  static GameAudio? _loaded;

  static Future<GameAudio?> load() async {
    if (_loaded != null) return _loaded;
    final engine = SoLoud.instance;
    try {
      await engine.init(bufferSize: _bufferFrames);
      // Paused chapter tracks retain their voices so they can resume in place.
      engine.setMaxActiveVoiceCount(
        engine.getMaxActiveVoiceCount() + MusicTrack.values.length,
      );
      final sources = <SoundCue, AudioSource>{};
      for (final cue in SoundCue.values) {
        sources[cue] = await engine.loadMem('${cue.name}.wav', cue.renderWav());
      }
      return _loaded = GameAudio._(sources);
    } catch (error) {
      if (engine.isInitialized) await engine.deinitAsync();
      debugPrint('Game sound unavailable: $error');
      return null;
    }
  }

  void play(SoundCue cue) => SoLoud.instance.play(_sources[cue]!);
  void stopEffects() {
    for (final cue in _sources.values) {
      for (final handle in cue.handles) {
        final engine = SoLoud.instance;
        if (!engine.getIsValidVoiceHandle(handle)) continue;
        engine.fadeVolume(handle, 0, _interruptFade);
        engine.scheduleStop(handle, _interruptFade);
      }
    }
  }

  final _tracks = <MusicTrack, Future<AudioSource>>{};
  final _voices = <MusicTrack, SoundHandle>{};
  MusicTrack? _wanted;
  int _request = 0;
  static const _bufferFrames = 512;
  static const _interruptFade = Duration(milliseconds: 90);
  static const _resumeFade = Duration(milliseconds: 110);
  static const _fadeOut = Duration(milliseconds: 180);
  static const _fadeIn = Duration(milliseconds: 320);

  Future<void> setMusic(MusicTrack? track) async {
    if (track == _wanted) return;
    _wanted = track;
    final request = ++_request;
    final engine = SoLoud.instance;
    for (final entry in _voices.entries) {
      final voice = entry.value;
      if (entry.key == track || !engine.getIsValidVoiceHandle(voice)) continue;
      if (engine.getPause(voice)) continue;
      final fade = track == null ? _interruptFade : _fadeOut;
      engine.fadeVolume(voice, 0, fade);
      // SoLoud checks scheduled pauses before mixing the buffer. Let the
      // last ramp reach the output before freezing this voice for resume.
      final buffer = Duration(
        microseconds:
            (_bufferFrames * Duration.microsecondsPerSecond / engine.sampleRate)
                .ceil(),
      );
      engine.schedulePause(voice, fade + buffer);
    }
    if (track == null) return;
    Future<AudioSource>? pending;
    try {
      pending = _tracks[track] ??= engine.loadAsset(
        'assets/music/${track.file}.wav',
        mode: LoadMode.disk,
      );
      final source = await pending;
      // The player may leave the board while the first disk stream opens.
      if (request != _request) return;
      var voice = _voices[track];
      final resuming = voice != null && engine.getIsValidVoiceHandle(voice);
      if (!resuming) {
        voice = engine.play(
          source,
          volume: 0,
          paused: true,
          looping: true,
          loopingEndAt: engine.getLength(source),
        );
        _voices[track] = voice;
      }
      // Unpausing also cancels a scheduled pause if Resume was tapped early.
      engine.setPause(voice, false);
      engine.fadeVolume(voice, .52, resuming ? _resumeFade : _fadeIn);
    } catch (error) {
      if (identical(_tracks[track], pending)) _tracks.remove(track);
      if (request == _request) _wanted = null;
      debugPrint('Music unavailable for ${track.file}: $error');
    }
  }
}
