import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'sound_cues.dart';

class GameAudio {
  GameAudio._(this._sources);

  final Map<SoundCue, AudioSource> _sources;
  static GameAudio? _loaded;

  static Future<GameAudio?> load() async {
    if (_loaded != null) return _loaded;
    final engine = SoLoud.instance;
    try {
      await engine.init(bufferSize: 512);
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
  void stop() => SoLoud.instance.stopAll();
}
