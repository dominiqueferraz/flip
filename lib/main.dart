import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout, kTouchSlop;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'about.dart';
import 'achievement_collection.dart';
import 'achievement_badge.dart';
import 'achievements.dart';
import 'discoveries.dart';
import 'art.dart';
import 'board.dart';
import 'board_help.dart';
import 'board_viewport.dart';
import 'catalog.dart';
import 'companion_panel.dart';
import 'levels.dart';
import 'level_order_migration.dart';
import 'level_stars.dart';
import 'game_audio.dart';
import 'haptics.dart';
import 'game_controls.dart';
import 'tutorial_bubble.dart';
import 'sound_cues.dart';
import 'group_browser.dart';
import 'play_header.dart';
import 'rules.dart';
import 'sunday_ink_paint.dart' show SundayInkPaint, SundayInkStarPainter;

const _appTitle = 'Beam Blips';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final chapters = await loadCatalog(
    rootBundle.loadString,
    playtest: const bool.fromEnvironment('MECHANIC_PLAYTEST'),
  );
  final timedChapters = const bool.fromEnvironment('MECHANIC_PLAYTEST')
      ? <Chapter>[]
      : await loadTimedBook(rootBundle.loadString);
  final insaneChapters = const bool.fromEnvironment('MECHANIC_PLAYTEST')
      ? <Chapter>[]
      : await loadInsaneBook(rootBundle.loadString);
  final settings = await SharedPreferences.getInstance();
  runApp(
    GameApp(
      chapters: chapters,
      timedChapters: timedChapters,
      insaneChapters: insaneChapters,
      settings: settings,
      audio: await GameAudio.load(),
    ),
  );
}

class GameApp extends StatelessWidget {
  const GameApp({
    super.key,
    required this.chapters,
    this.timedChapters = const [],
    this.insaneChapters = const [],
    required this.settings,
    this.audio,
  });
  final List<Chapter> chapters, timedChapters, insaneChapters;
  final SharedPreferences settings;
  final GameAudio? audio;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: _appTitle,
    debugShowCheckedModeBanner: false,
    home: GameScreen(
      chapters: chapters,
      timedChapters: timedChapters,
      insaneChapters: insaneChapters,
      settings: settings,
      audio: audio,
    ),
  );
}

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.chapters,
    this.timedChapters = const [],
    this.insaneChapters = const [],
    required this.settings,
    this.audio,
  });
  final List<Chapter> chapters, timedChapters, insaneChapters;
  final SharedPreferences settings;
  final GameAudio? audio;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

enum _Page { styles, home, chapters, levels, play, pause }

enum _Book { classic, timed, insane }

enum _CompletionAction { home, book, chapter, next, retry }

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _normalPace = 1;
  static const speeds = [
    (label: 'Slow', flex: 5, beatsPerSecond: 2.2),
    (label: 'Normal', flex: 7, beatsPerSecond: 3.0),
    (label: 'Fast', flex: 5, beatsPerSecond: 4.2),
    (label: 'Super Fast', flex: 9, beatsPerSecond: 6.0),
  ];
  PlayStyle style = PlayStyle.zen;
  static const _icons = MethodChannel('beam_blips/app_icon');
  bool get _usesHomeScreenIcon =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  bool _changingIcon = false;
  _Page page = _Page.styles;
  bool resumeTicker = false;
  _Page chaptersOrigin = _Page.home;
  int browsingChapter = 0;
  _Book book = _Book.classic;
  List<Chapter> _bookChapters(_Book choice) => switch (choice) {
    _Book.classic => widget.chapters,
    _Book.timed => widget.timedChapters,
    _Book.insane => widget.insaneChapters,
  };
  List<Chapter> get chapters => _bookChapters(book);
  String _bookName(_Book choice) => switch (choice) {
    _Book.classic => 'Classic',
    _Book.timed => 'Time',
    _Book.insane => 'Challenge',
  };

  late bool _playedClassicOpener;

  bool _loadPlayedClassicOpener() {
    final prefs = widget.settings;
    final first = widget.chapters.first.levels.first;
    // Older versions recorded the launch lesson when the player set off.
    return prefs.getBool('played.${first.id}') == true ||
        _finished(first) ||
        PlayStyle.values.any(
          (edition) =>
              prefs.getBool('tutorial.${edition.name}.${first.id}') == true,
        );
  }

  bool _bookLocked(_Book choice) =>
      choice != _Book.classic && !_playedClassicOpener;

  void _openBook(_Book choice) {
    if (_bookLocked(choice)) return;
    setState(() {
      if (book != choice) {
        book = choice;
        chapterIndex = levelIndex = 0;
        _reset();
      }
      if (choice == _Book.insane) {
        _insaneLegacyUnlocks = {
          ..._loadInsaneLegacyUnlocks(),
          ..._loadDifficultyAuditUnlocks(),
        };
      } else if (choice == _Book.timed) {
        _timedLegacyUnlocks = {
          ..._loadTimedLegacyUnlocks(),
          ..._loadDifficultyAuditUnlocks(),
        };
      }
      _bookPosition = _loadBookPosition();
      browsingChapter = _bookPosition.$1;
      chaptersOrigin = _Page.home;
      page = _Page.chapters;
    });
  }

  SceneArt get art => SceneArt(style, switch (page) {
    _Page.home => widget.chapters.first.id,
    _Page.levels => chapters[browsingChapter].id,
    _ => chapter.id,
  });
  int chapterIndex = 0, levelIndex = 0;
  var _bookPosition = (0, 0);
  late final Set<String> _legacyUnlocks;
  Set<String> _insaneLegacyUnlocks = {};
  Set<String> _timedLegacyUnlocks = {};
  String get _continueKey => 'continue.${chapters.first.levels.first.id}';
  String _saveKey(String key) =>
      book == _Book.classic ? key : '${style.name}.$key';

  // Older releases wrote shared timed progress. Both books inherit that
  // snapshot until they write their own stars, clear or saved position.
  String _readKey(String key) {
    final scoped = _saveKey(key);
    return widget.settings.containsKey(scoped) ? scoped : key;
  }

  Chapter get chapter => chapters[chapterIndex];
  Level get level => chapter.levels[levelIndex];
  String get chapterName => art.chapterName(
    art.parade ? chapter.name : chapter.zenName ?? chapter.name,
  );
  String get guide => art.parade ? chapter.guide : chapter.zenGuide;
  String get _tutorialKey =>
      'tutorial.${style.name}.${level.tutorialId ?? level.id}';
  bool _hasLearned(String key) =>
      widget.settings.getBool(key) ??
      (level.tutorialId == null && _finished(level));

  String? get launchLesson {
    if (_hasLearned(_tutorialKey)) return null;
    return (art.parade ? level.tutorial : level.zenTutorial) ??
        (!level.timed && levelIndex == 0 && guide.isNotEmpty ? guide : null);
  }

  // Keep the obstacle visible while its first lesson pauses the board.
  Alignment? get _obstacleLessonAlignment {
    if (!level.timed && !level.insane) return null;
    final row =
        level.gates.keys.firstOrNull?.y ??
        level.sweepers.firstOrNull?.start.y ??
        level.studio.beams.firstOrNull?.a.y;
    if (row == null) return null;
    return FractionalOffset(.5, row < level.height ~/ 2 ? .83 : .17);
  }

  bool get _hasFlipLesson => level.id == 'flip-1';
  bool get _teachingFlip =>
      _hasFlipLesson && !_hasLearned('$_tutorialKey.flip');
  bool get awaitingTutorialFlip =>
      _teachingFlip &&
      running &&
      run.taps == 0 &&
      level.mirrors.containsKey(run.targetCell);

  String get levelTitle => art.parade ? level.title : level.zenTitle;
  String get objective => art.parade ? level.goal : level.zenGoal;

  late final AchievementLedger _ledger;
  late DiscoveryRun _discoveryRun;
  String? _discoveryId, _noticeBoard;
  bool _runWasPresented = false;

  final _achievementPosition = AchievementBrowserPosition();
  late List<Achievement> _achievements;
  void _refreshAchievements() => _achievements = _ledger.collection(style);
  bool get _hasCollection =>
      !widget.chapters.first.levels.first.id.startsWith('playtest-');

  late Run run;
  late List<Run> route;
  List<Run> recentBeats = const [];
  late int pace;
  bool _doubleTimedPace = false;
  double get beatsPerSecond => level.timed
      ? speeds[_normalPace].beatsPerSecond * (_doubleTimedPace ? 2 : 1)
      : speeds[pace].beatsPerSecond;
  late final Ticker ticker;
  final fraction = ValueNotifier(0.0);
  bool showMirrorContact = false;
  double lastFlip = double.negativeInfinity;
  final runClock = WidgetsBinding.instance.samplingClock.stopwatch();
  String get elapsedLabel =>
      '${((runClock.elapsedMicroseconds / 100000).ceil() / 10).toStringAsFixed(1)}s';
  Duration previous = Duration.zero;
  double exitDrop = 1;
  int newlyEarnedStars = 0;
  int? pointer;
  Timer? _previewTimer;
  Offset? _launchOrigin;
  bool _previewingArt = false;
  bool get _waitingToLaunch => !running && !run.won && run.beat == 0;
  double held = 0, restartIn = 0;
  bool running = false, keyboardHeld = false;
  int stars(Level level) =>
      widget.settings.getInt(_readKey('stars.${level.id}')) ?? 0;

  static const _hapticsKey = 'haptics';
  bool get _hapticsOn => widget.settings.getBool(_hapticsKey) ?? true;

  static const _soundKey = 'sound';
  bool get _soundOn => widget.settings.getBool(_soundKey) ?? true;

  static const _musicKey = 'music';
  bool get _musicOn => widget.settings.getBool(_musicKey) ?? true;
  bool _foreground = true;

  void _syncMusic() {
    final playing = _foreground && page == _Page.play && !run.won && _musicOn;
    widget.audio?.setMusic(
      playing ? MusicTrack.forBoard(chapter.id, style) : null,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (_foreground == foreground) return;
    _foreground = foreground;
    if (_foreground) {
      if (running && ticker.isActive && run.collision == null) runClock.start();
      _syncMusic();
    } else {
      setState(_clearPlayPointer);
      runClock.stop();
      widget.audio?.stopEffects();
      widget.audio?.setMusic(null);
    }
  }

  void _playSound(SoundCue cue) {
    if (_foreground && _soundOn) widget.audio?.play(cue);
  }

  void _setSoundEnabled(bool enabled) {
    setState(() {
      widget.settings.setBool(_soundKey, enabled);
    });
    if (enabled) {
      _playSound(SoundCue.launch);
    } else {
      runClock.stop();
      widget.audio?.stopEffects();
    }
  }

  bool _finished(Level l) =>
      (stars(l) & (l.timed ? finishStar | timedPaceStar : finishStar)) != 0 ||
      (widget.settings.getBool(_readKey('finished.${l.id}')) ?? false);

  bool _isUnlocked(int group, int index) {
    final levels = chapters[group].levels;
    if ((group == 0 && index == 0) ||
        _finished(levels[index]) ||
        _legacyUnlocks.contains(levels[index].id) ||
        (book == _Book.timed &&
            _timedLegacyUnlocks.contains(levels[index].id)) ||
        (book == _Book.insane &&
            _insaneLegacyUnlocks.contains(levels[index].id))) {
      return true;
    }
    final previous = index > 0
        ? levels[index - 1]
        : chapters[group - 1].levels.last;
    return _finished(previous);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    pace = (widget.settings.getInt('pace') ?? _normalPace).clamp(
      0,
      speeds.length - 1,
    );
    // Preserve a mute from either edition until the player changes it.
    for (final key in [_soundKey, _musicKey]) {
      if (!widget.settings.containsKey(key) &&
          PlayStyle.values.any(
            (edition) =>
                widget.settings.getBool('$key.${edition.name}') == false,
          )) {
        widget.settings.setBool(key, false);
      }
    }
    final saved = widget.settings.getString('playStyle');
    for (final option in PlayStyle.values) {
      if (option.name == saved) {
        style = option;
        page = _Page.home;
      }
    }
    _playedClassicOpener = _loadPlayedClassicOpener();
    _ledger = AchievementLedger(widget.settings, [
      widget.chapters,
      widget.timedChapters,
      widget.insaneChapters,
    ]);
    _refreshAchievements();
    _legacyUnlocks = {
      ..._loadLegacyUnlocks(),
      ..._loadDifficultyAuditUnlocks(),
    };
    ticker = createTicker(_tick);
    _reset();
  }

  Set<String> _loadLegacyUnlocks() {
    if (_continueKey != 'continue.flip-1') return {};
    const key = 'campaign.unlocksBeforeReorder';
    final saved = widget.settings.getStringList(key);
    if (saved != null) return saved.toSet();

    // The original campaign followed the numeric part of each stable board ID.
    final original = [
      for (final chapter in chapters.takeWhile(
        (chapter) => !studioChapters.contains(chapter.id),
      ))
        for (var i = 1; i <= 20; i++) '${chapter.id}-$i',
    ];
    final unlocked = <String>{};
    for (var i = 1; i < original.length; i++) {
      final stars = widget.settings.getInt('stars.${original[i - 1]}') ?? 0;
      if ((stars & finishStar) != 0) unlocked.add(original[i]);
    }
    widget.settings.setStringList(key, unlocked.toList());
    return unlocked;
  }

  Set<String> _loadInsaneLegacyUnlocks() {
    final key = _saveKey('insane.unlocksBeforeReorder');
    final saved = widget.settings.getStringList(key);
    if (saved != null) return saved.toSet();

    // Snapshot the old numeric order before the first run under the new order.
    // Each edition keeps the successors its own previously completed boards opened.
    final unlocked = <String>{};
    var previousFinished = false;
    for (final chapter in widget.insaneChapters) {
      for (var slot = 1; slot <= chapter.levels.length; slot++) {
        final id = '${chapter.id}-$slot';
        if (previousFinished) unlocked.add(id);
        final stars = widget.settings.getInt(_readKey('stars.$id')) ?? 0;
        previousFinished = (stars & finishStar) != 0;
      }
    }
    widget.settings.setStringList(key, unlocked.toList());
    return unlocked;
  }

  Set<String> _loadTimedLegacyUnlocks() {
    if (_continueKey != 'continue.timed-stones-1') return {};
    final key = _saveKey('timed.unlocksBeforeDifficultyReorder');
    final saved = widget.settings.getStringList(key);
    if (saved != null) return saved.toSet();

    // Timed boards originally appeared in numeric ID order within each chapter.
    // Snapshot the old successors before any clears in the new order.
    final unlocked = <String>{};
    Level? previous;
    for (final group in chapters) {
      final byId = {for (final level in group.levels) level.id: level};
      for (var n = 1; n <= group.levels.length; n++) {
        final level = byId['${group.id}-$n'];
        if (level == null) continue;
        if (previous != null && _finished(previous)) unlocked.add(level.id);
        previous = level;
      }
    }
    widget.settings.setStringList(key, unlocked.toList());
    return unlocked;
  }

  Set<String> _loadDifficultyAuditUnlocks() {
    final (first, prefix) = switch (book) {
      _Book.classic => ('flip-1', 'campaign'),
      _Book.timed => ('timed-stones-1', 'timed'),
      _Book.insane => ('insane-1-1', 'insane'),
    };
    if (chapters.first.levels.first.id != first) return {};
    Set<String> snapshot(String version, List<Level> Function(Chapter) order) {
      final key = _saveKey('$prefix.unlocksBefore$version');
      final saved = widget.settings.getStringList(key);
      if (saved != null) return saved.toSet();

      // Include chapter boundaries and timed finishes with zero stars.
      final unlocked = <String>{};
      var previousFinished = true;
      for (final chapter in chapters) {
        for (final level in order(chapter)) {
          if (previousFinished) unlocked.add(level.id);
          previousFinished = _finished(level);
        }
      }
      widget.settings.setStringList(key, unlocked.toList());
      return unlocked;
    }

    return {
      ...snapshot('DifficultyAudit', levelsBeforeDifficultyAudit),
      ...snapshot('SolutionAudit', levelsBeforeSolutionAudit),
      if (book == _Book.classic) ...snapshot('Numbered', levelsBeforeNumbered),
    };
  }

  (int, int) _loadBookPosition() {
    final saved =
        widget.settings.getString(_readKey(_continueKey)) ??
        (book == _Book.classic ? widget.settings.getString('lastLevel') : null);
    (int, int)? firstUnfinished;
    (int, int)? savedClear;
    for (final (group, chapter) in chapters.indexed) {
      for (final (index, level) in chapter.levels.indexed) {
        final finished = _finished(level);
        if (!_isUnlocked(group, index)) continue;
        if (level.id == saved) {
          if (!finished) return (group, index);
          savedClear = (group, index);
        }
        if (!finished) firstUnfinished ??= (group, index);
      }
    }
    return firstUnfinished ?? savedClear ?? (0, 0);
  }

  int _initialLevelIndex(int group) {
    if (_bookPosition.$1 == group) return _bookPosition.$2;
    final levels = chapters[group].levels;
    for (var i = 0; i < levels.length; i++) {
      if (_isUnlocked(group, i) && !_finished(levels[i])) return i;
    }
    return 0;
  }

  void _rememberLevel((int, int) position) {
    final (group, index) = position;
    widget.settings.setString(
      _saveKey(_continueKey),
      chapters[group].levels[index].id,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.audio?.setMusic(null);
    widget.audio?.stopEffects();
    _previewTimer?.cancel();
    runClock.stop();
    ticker.dispose();
    fraction.dispose();
    super.dispose();
  }

  void _reset() {
    runClock
      ..stop()
      ..reset();
    ticker.stop();
    previous = Duration.zero;
    running = false;
    lastFlip = double.negativeInfinity;
    keyboardHeld = false;
    _clearPlayPointer();
    held = 0;
    restartIn = 0;
    exitDrop = 1;
    newlyEarnedStars = 0;
    showMirrorContact = false;
    fraction.value = 0;
    recentBeats = const [];
    if (_noticeBoard != level.id || _runWasPresented) _discoveryId = null;
    _noticeBoard = level.id;
    _runWasPresented = false;
    _discoveryRun = DiscoveryRun(boardDiscovery(chapter, level));
    run = Run(level);
    route = preview(run);
    if (level.timed && page == _Page.play && launchLesson == null) _launch();
  }

  void _launch() {
    running = true;
    if (_foreground) runClock.start();
    _playSound(SoundCue.launch);
    if (_foreground && _hapticsOn) HapticFeedback.lightImpact();
    ticker.start();
  }

  void _press() {
    if (!_foreground || _previewingArt || run.won || run.collision != null) {
      return;
    }
    if (_launchOrigin != null) _clearPlayPointer();
    held = 0;
    setState(() {
      if (running) {
        if (awaitingTutorialFlip) {
          previous = Duration.zero;
          runClock.start();
          ticker.start();
        }
        if (_teachingFlip) widget.settings.setBool('$_tutorialKey.flip', true);
        lastFlip = run.beat + fraction.value;
        run.flip();
        _playSound(run.flipped ? SoundCue.flipOn : SoundCue.flipOff);
        if (_hapticsOn) HapticFeedback.selectionClick();
        route = preview(run);
      } else {
        if (!_playedClassicOpener &&
            book == _Book.classic &&
            chapterIndex == 0 &&
            levelIndex == 0) {
          _playedClassicOpener = true;
          widget.settings.setBool('played.${level.id}', true);
        }
        if (launchLesson != null) widget.settings.setBool(_tutorialKey, true);
        _launch();
      }
    });
  }

  void _tick(Duration elapsed) {
    final dt = min(.05, (elapsed - previous).inMicroseconds / 1000000);
    previous = elapsed;
    if (!_foreground) return;
    if (run.won) {
      setState(() {
        exitDrop = MediaQuery.disableAnimationsOf(context)
            ? 1
            : min(1, exitDrop + dt / .38);
      });
      if (exitDrop == 1) _showCompletion();
      return;
    }
    if (run.collision != null) {
      restartIn -= dt;
      if (restartIn <= 0) setState(_reset);
      return;
    }
    final holding = !level.timed && (pointer != null || keyboardHeld);
    if (holding) {
      final wasSlow = held > .26;
      held += dt;
      if (!wasSlow && held > .26) {
        _playSound(SoundCue.slow);
        if (level.insane && !run.usedSlowdown) {
          run.markSlowdownUsed();
          route = preview(run);
        }
      }
    }
    final holdSpeed = level.insane ? .12 : .30;
    var f =
        fraction.value +
        dt * beatsPerSecond * (holding && held > .26 ? holdSpeed : 1);
    showMirrorContact = false;
    if (f >= 1) {
      f -= 1;
      setState(() {
        recentBeats = [
          ...recentBeats.skip(recentBeats.length == 3 ? 1 : 0),
          run,
        ];
        final next = route[1];
        if (_hapticsOn) beatHaptic(run, next)?.call();
        if (_foreground && _soundOn && widget.audio != null) {
          for (final cue in beatSounds(run, next)) {
            widget.audio!.play(cue);
          }
        }
        final alreadyObserved = _discoveryRun.observed;
        _discoveryRun.step(run, next);
        if (!alreadyObserved && _discoveryRun.immediate) {
          final kind = _discoveryRun.kind!;
          final uses = _ledger.uses(kind);
          if (_ledger.recordUse(kind, level.id)) _discoveryId = kind.name;
          if (uses != _ledger.uses(kind)) _refreshAchievements();
        }
        run = next;
        // A display refresh can straddle the turn. Paint its exact contact once
        // and retain the clock remainder for the next frame and input timing.
        showMirrorContact = level.insane
            ? run.balls.any(
                (ball) =>
                    !ball.docked &&
                    !ball.bounced &&
                    level.mirrors.containsKey(ball.position),
              )
            : run.collision == null &&
                  (level.mirrors.containsKey(run.position) ||
                      level.amber.containsKey(run.position) ||
                      run.mechanic.mirrorAt(run.position, run.beat) != null);
        route = preview(run);
        if (awaitingTutorialFlip) {
          runClock.stop();
          ticker.stop();
          f = 0;
        }
        if (run.won) {
          runClock.stop();
          _syncMusic();
          exitDrop =
              level.exit != null && !MediaQuery.disableAnimationsOf(context)
              ? 0
              : 1;
          running = false;
          f = 0;
          final before = _achievements;
          final previousStars = stars(level);
          final earned = run.starsAt(
            runClock.elapsed,
            doublePace: _doubleTimedPace,
          );
          if (level.canFinishWithoutStars) {
            widget.settings.setBool(_saveKey('finished.${level.id}'), true);
          }
          newlyEarnedStars = earned & ~previousStars;
          widget.settings.setInt(
            _saveKey('stars.${level.id}'),
            previousStars | earned,
          );
          final discovered = _ledger.recordFinish(
            _discoveryRun,
            level,
            style,
            earned,
            _discoveryRun.finishEvidence(run),
          );
          if (discovered) _discoveryId = _discoveryRun.kind!.name;
          _refreshAchievements();
          final after = _achievements;
          for (var i = 0; i < after.length; i++) {
            if (after[i].count == before[i].count) continue;
            if (after[i].id == 'chapter.${chapter.id}' && after[i].earned) {
              _discoveryId = after[i].id;
            }
          }
          _rememberLevel(_nextPosition);
        } else if (run.collision != null) {
          runClock.stop();
          restartIn = .7;
          f = 0;
        }
      });
    }
    fraction.value = f;
    if (run.won && exitDrop == 1) _showCompletion();
  }

  Achievement? get _currentDiscovery => _discoveryId == null
      ? null
      : _achievements.where((e) => e.id == _discoveryId).firstOrNull;

  Widget _achievementAction(Achievement discovery) {
    void open() => _settings(openCollection: true, focusId: discovery.id);
    final scene = art;
    final ink = scene.parade ? SundayInkPaint.ink : scene.ink;
    return Semantics(
      button: true,
      label: 'Achievement earned, ${discovery.title}',
      hint: 'View in collection',
      onTap: open,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: open,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: ink.withValues(alpha: .18)),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 50),
                  child: Text(
                    'Achievement earned',
                    style: TextStyle(
                      color: ink.withValues(alpha: .78),
                      fontSize: 12,
                      letterSpacing: .25,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Row(
                  children: [
                    AchievementBadge(entry: discovery, scene: scene, size: 38),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        discovery.title,
                        style: TextStyle(
                          color: ink,
                          fontFamily: scene.headingFont,
                          fontSize: 18,
                          height: 1.12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: ink.withValues(alpha: .64),
                      size: 18,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showCompletion() async {
    ticker.stop();
    _runWasPresented = true;
    final discovery = _currentDiscovery;
    final completedLevel = level;
    final earned = stars(completedLevel);
    final revealOrder = [
      for (var i = 0; i < completedLevel.challenges.length; i++)
        if ((newlyEarnedStars & (1 << i)) != 0) i,
    ];
    final scene = art;
    final theme = _theme;
    const actions = [
      (_CompletionAction.home, 'Home', Icons.home_outlined),
      (_CompletionAction.book, 'Book', Icons.menu_book_outlined),
      (_CompletionAction.chapter, 'Chapter', Icons.bookmark_outline),
      (_CompletionAction.next, 'Next', Icons.arrow_forward_rounded),
      (_CompletionAction.retry, 'Retry', Icons.replay_rounded),
    ];
    Widget actionButton(
      BuildContext context,
      _CompletionAction action,
      String label,
      IconData icon,
    ) {
      final primary = action == _CompletionAction.next;
      return OutlinedButton(
        autofocus: primary,
        style: gameActionStyle(scene, primary: primary, horizontalPadding: 8),
        onPressed: () => Navigator.pop(context, action),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
          ],
        ),
      );
    }

    final action = await showDialog<_CompletionAction>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyR): () =>
              Navigator.pop(dialogContext, _CompletionAction.retry),
        },
        child: Theme(
          data: theme,
          child: PopScope(
            canPop: false,
            child: _starCard(
              scene: scene,
              title: level.timed ? 'Cleared · $elapsedLabel' : 'Cleared',
              singleLineTitle: level.timed,
              level: completedLevel,
              earned: earned,
              revealOrder: revealOrder,
              achievement: _hasCollection && discovery != null
                  ? _achievementAction(discovery)
                  : null,
              actions: LayoutBuilder(
                builder: (context, space) {
                  final scroll =
                      space.maxWidth < 276 ||
                      MediaQuery.textScalerOf(context).scale(14) > 14;
                  final row = Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: switch (space.maxWidth) {
                      >= 400 => 12,
                      >= 300 => 8,
                      _ => 4,
                    },
                    children: [
                      for (final (action, label, icon) in actions)
                        if (scroll)
                          actionButton(dialogContext, action, label, icon)
                        else
                          Flexible(
                            // Chapter is the longest label in the row.
                            flex: action == _CompletionAction.chapter ? 5 : 4,
                            child: actionButton(
                              dialogContext,
                              action,
                              label,
                              icon,
                            ),
                          ),
                    ],
                  );
                  if (!scroll) return row;
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    primary: false,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: space.maxWidth),
                      child: row,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case _CompletionAction.home:
        _home();
      case _CompletionAction.book:
        _browseFromLevel(_Page.chapters, returnTo: _Page.home);
      case _CompletionAction.chapter:
        _browseFromLevel(_Page.levels, returnTo: _Page.home);
      case _CompletionAction.next:
        _next();
      case _CompletionAction.retry:
        _playLevel(chapterIndex, levelIndex);
      case null:
        break;
    }
  }

  (int, int) get _nextPosition => levelIndex + 1 < chapter.levels.length
      ? (chapterIndex, levelIndex + 1)
      : ((chapterIndex + 1) % chapters.length, 0);

  void _next() {
    final (group, index) = _nextPosition;
    _playLevel(group, index);
  }

  void _browseFromLevel(_Page destination, {_Page? returnTo}) => setState(() {
    browsingChapter = chapterIndex;
    _bookPosition = (chapterIndex, levelIndex);
    chaptersOrigin = returnTo ?? page;
    if (chaptersOrigin == _Page.play) {
      _suspendRun();
      chaptersOrigin = _Page.pause;
    }
    page = destination;
  });

  void _playLevel(int group, int index) {
    if (!_isUnlocked(group, index)) return;
    setState(() {
      _rememberLevel((group, index));
      chapterIndex = group;
      levelIndex = index;
      page = _Page.play;
      _reset();
      resumeTicker = false;
    });
    _syncMusic();
  }

  Future<void> _changeTimedPace() async {
    if (run.won) return;
    final lessonKey = 'tutorial.${style.name}.timedDoublePace';
    if (!_doubleTimedPace && widget.settings.getBool(lessonKey) != true) {
      _suspendRun();
      final start = await showDialog<bool>(
        context: context,
        builder: (context) => Theme(
          data: _theme,
          child: Material(
            type: MaterialType.transparency,
            child: TutorialBubble(
              art: art,
              launching: false,
              showActionHint: false,
              lesson:
                  'Start a new run at twice the pace. Finish in ${timedDoublePaceLimit.inSeconds}s or less to earn the 2× star.',
              actions: Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Keep Normal'),
                  ),
                  OutlinedButton(
                    style: gameActionStyle(art, primary: true),
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Start 2×'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (!mounted) return;
      if (start != true) {
        _resume();
        return;
      }
      widget.settings.setBool(lessonKey, true);
    }
    setState(() {
      _doubleTimedPace = !_doubleTimedPace;
      resumeTicker = false;
      _reset();
    });
    _syncMusic();
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event.logicalKey == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) {
        keyboardHeld = true;
        _press();
      }
      if (event is KeyUpEvent) keyboardHeld = false;
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.keyR) {
      setState(_reset);
      _syncMusic();
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.enter &&
        run.won) {
      _next();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  ThemeData get _theme {
    final scene = art;
    final ink = scene.ink, paper = scene.paper;
    final scheme = ColorScheme.fromSeed(
      seedColor: ink,
      brightness: scene.dark ? Brightness.dark : Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme.copyWith(primary: ink, onPrimary: paper),
      scaffoldBackgroundColor: paper,
      chipTheme: ChipThemeData(
        backgroundColor: paper,
        secondarySelectedColor: scene.parade ? SundayInkPaint.mint : ink,
        labelStyle: TextStyle(color: ink, fontFamily: scene.headingFont),
        secondaryLabelStyle: TextStyle(
          color: scene.parade ? ink : paper,
          fontFamily: scene.headingFont,
          fontWeight: FontWeight.w700,
        ),
        checkmarkColor: scene.parade ? ink : paper,
        side: BorderSide(color: ink, width: scene.parade ? 2 : 1),
        shape: gameControlShape(scene),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: gameActionStyle(scene),
      ),
    );
  }

  void _suspendRun() {
    widget.audio?.setMusic(null);
    widget.audio?.stopEffects();
    runClock.stop();
    resumeTicker = ticker.isActive;
    ticker.stop();
    keyboardHeld = false;
    _clearPlayPointer();
  }

  Widget _starTargets(
    SceneArt scene,
    Level level,
    int earned, [
    List<int> revealOrder = const [],
  ]) => Wrap(
    alignment: WrapAlignment.center,
    runSpacing: 8,
    children: [
      for (final (i, target) in level.challengesFor(ink: scene.parade).indexed)
        FractionallySizedBox(
          widthFactor: 1 / 3,
          child: _ChallengeStar(
            scene: scene,
            label: target,
            earned: (earned & (1 << i)) != 0,
            revealIndex: revealOrder.indexOf(i),
          ),
        ),
    ],
  );

  Widget _starCard({
    required SceneArt scene,
    required String title,
    required Level level,
    required int earned,
    required Widget actions,
    Widget? achievement,
    List<int> revealOrder = const [],
    bool singleLineTitle = false,
  }) => Dialog(
    constraints: const BoxConstraints.tightFor(width: 520),
    insetPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 24),
    backgroundColor: scene.dialogPaper,
    elevation: 1,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(scene.parade ? 10 : 18),
    ),
    child: LayoutBuilder(
      builder: (context, bounds) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                    child: Semantics(
                      header: true,
                      child: _cardTitle(
                        title,
                        _heading(28).copyWith(
                          fontWeight: scene.parade
                              ? FontWeight.w600
                              : FontWeight.w400,
                          fontStyle: scene.parade
                              ? FontStyle.italic
                              : FontStyle.normal,
                        ),
                        singleLine: singleLineTitle,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 324),
                      child: _starTargets(scene, level, earned, revealOrder),
                    ),
                  ),
                  ?achievement,
                ],
              ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: bounds.maxHeight * .48),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 3, 12, 10),
                child: actions,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  void _pause() {
    _suspendRun();
    setState(() => page = _Page.pause);
  }

  Future<void> _confirmStarReset() async {
    final hasStars = stars(level) != 0;
    final editions = book == _Book.classic ? 'both editions' : style.label;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Theme(
        data: _theme,
        child: AlertDialog(
          scrollable: true,
          titlePadding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          title: Text(hasStars ? 'Reset level stars?' : 'Restart level?'),
          content: Text(
            hasStars
                ? 'Clear the saved stars for $levelTitle in $editions and restart.'
                : '$levelTitle has no saved stars.',
          ),
          actions: [
            OutlinedButton(
              autofocus: true,
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(hasStars ? 'Clear stars' : 'Restart'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || confirmed != true) return;
    // Older saves use the Finish star as the only record of a clear.
    _ledger.preserveBeforeStarReset(level, style);
    if (_finished(level)) {
      widget.settings.setBool(_saveKey('finished.${level.id}'), true);
    }
    // An explicit zero overrides the legacy shared score in edition-specific books.
    widget.settings.setInt(_saveKey('stars.${level.id}'), 0);
    _playLevel(chapterIndex, levelIndex);
  }

  void _resume() {
    setState(() => page = _Page.play);
    _syncMusic();
    if (resumeTicker || (running && !awaitingTutorialFlip)) {
      if (_foreground && running && run.collision == null) runClock.start();
      previous = Duration.zero;
      ticker.start();
    }
    resumeTicker = false;
  }

  void _home() {
    widget.audio?.setMusic(null);
    widget.audio?.stopEffects();
    setState(() {
      book = _Book.classic;
      _doubleTimedPace = false;
      chapterIndex = 0;
      levelIndex = 0;
      _reset();
      resumeTicker = false;
      page = _Page.home;
    });
  }

  Future<void> _settings({bool openCollection = false, String? focusId}) async {
    final previousStyle = style;
    final origin = page;
    final navigator = Navigator.of(context);
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => DefaultTabController(
          length: _hasCollection ? 3 : 2,
          initialIndex: openCollection ? 2 : 0,
          child: StatefulBuilder(
            builder: (context, refresh) => Theme(
              data: _theme,
              child: _settingsScreen(context, refresh, focusId: focusId),
            ),
          ),
        ),
      ),
    );
    if (!mounted || style == previousStyle || book == _Book.classic) return;
    if (origin == _Page.pause) {
      _home();
    } else if (origin == _Page.play) {
      // The clear card belongs to the edition that completed the run.
      navigator.pop(_CompletionAction.home);
    }
  }

  Future<void> _selectStyle(PlayStyle option) async {
    setState(() {
      style = option;
      _refreshAchievements();
      if (page == _Page.styles) page = _Page.home;
      _changingIcon = _usesHomeScreenIcon;
    });
    widget.settings.setString('playStyle', option.name);
    if (!_changingIcon) return;
    try {
      await _icons.invokeMethod<void>('setAlternateIcon', switch (option) {
        PlayStyle.pocket => null,
        PlayStyle.zen => 'Zen',
      });
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Couldn’t change the Home Screen icon.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _changingIcon = false);
    }
  }

  void _back() {
    if (_previewingArt) {
      setState(_clearPlayPointer);
      return;
    }
    switch (page) {
      case _Page.levels:
        setState(() => page = _Page.chapters);
      case _Page.chapters:
        if (chaptersOrigin == _Page.home) {
          _home();
        } else {
          setState(() => page = chaptersOrigin);
        }
      case _Page.play:
        _pause();
      case _Page.pause:
        _resume();
      case _Page.styles:
      case _Page.home:
        break;
    }
  }

  TextStyle _heading(double size) => art.heading(size);

  Widget _styleChoices({
    required bool initial,
    required ValueChanged<PlayStyle> onSelect,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final option in PlayStyle.values)
          _styleChoice(
            option,
            selected: !initial && style == option,
            onSelect: onSelect,
          ),
        if (_usesHomeScreenIcon)
          const Text('Your choice also sets the Home Screen icon.'),
      ],
    );
  }

  Widget _styleChoice(
    PlayStyle option, {
    required bool selected,
    required ValueChanged<PlayStyle> onSelect,
  }) {
    final sample = SceneArt(option, 'flip');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: sample.paper,
          surfaceTintColor: Colors.transparent,
          shape: gameControlShape(
            sample,
            side: BorderSide(
              color: sample.ink,
              width: selected ? 3 : (sample.parade ? 2 : 1),
            ),
          ),
          borderOnForeground: true,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage(sample.backdrop),
                fit: BoxFit.cover,
              ),
            ),
            child: InkWell(
              overlayColor: WidgetStateProperty.resolveWith(
                (states) =>
                    states.intersection({
                      WidgetState.pressed,
                      WidgetState.hovered,
                      WidgetState.focused,
                    }).isEmpty
                    ? null
                    : sample.ink.withValues(alpha: .08),
              ),
              onTap: _changingIcon ? null : () => onSelect(option),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Image.asset(
                      sample.parade
                          ? 'assets/art/sprites/pocket-blip.png'
                          : 'assets/art/sprites/zen-flip-animal.webp',
                      width: 64,
                      height: 68,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        option.label,
                        style: TextStyle(
                          color: sample.ink,
                          fontSize: 22,
                          fontFamily: sample.headingFont,
                          fontWeight: sample.parade
                              ? FontWeight.w900
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    Icon(
                      selected ? Icons.check_circle : Icons.chevron_right,
                      color: sample.ink,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _menu(Widget child) => Center(
    child: SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width <= 480 ? 10 : 24,
        vertical: 16,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: child,
      ),
    ),
  );

  static const _homeActionLayout = ButtonStyle(
    alignment: AlignmentDirectional.centerStart,
    padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20)),
    iconSize: WidgetStatePropertyAll(20),
  );

  Widget _bookEntry(_Book choice, {required bool spacious}) {
    final groups = _bookChapters(choice);
    final locked = _bookLocked(choice);
    final cover = SceneArt(style, groups.first.id);
    final name = _bookName(choice);
    final count = groups.length;
    final picture = cover.parade
        ? choice != _Book.classic
              ? cover.detailArt
              : 'assets/art/sprites/pocket-fault_lines-detail.webp'
        : cover.zenEmblem;
    return OutlinedButton(
      onPressed: locked ? null : () => _openBook(choice),
      style: gameActionStyle(cover),
      child: Row(
        children: [
          Container(
            width: spacious ? 84 : 60,
            height: spacious ? 104 : 74,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Color.lerp(cover.paper, Colors.white, .32),
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: cover.ink.withValues(alpha: .58)),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: cover.parade
                      ? EdgeInsets.zero
                      : const EdgeInsets.fromLTRB(9, 5, 4, 5),
                  child: Image.asset(
                    picture,
                    fit: cover.parade ? BoxFit.cover : BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),
                PositionedDirectional(
                  start: 0,
                  top: 0,
                  bottom: 0,
                  width: 5,
                  child: ColoredBox(color: cover.ink.withValues(alpha: .40)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name,
                    style: _heading(spacious ? 32 : 27)
                        .copyWith(color: cover.ink),
                  ),
                ),
                Text(
                  locked
                      ? 'Play Classic 1 first'
                      : count == 1
                      ? '1 chapter'
                      : '$count chapters',
                  style: TextStyle(color: cover.ink),
                ),
              ],
            ),
          ),
          Icon(locked ? Icons.lock_outline : Icons.chevron_right),
        ],
      ),
    );
  }

  Widget _homeScreen() => LayoutBuilder(
    builder: (context, space) {
      final split = space.maxWidth >= 720 && space.maxWidth > space.maxHeight;
      final spacious = split ? space.maxHeight >= 460 : space.maxWidth >= 560;
      final logo = AspectRatio(
        aspectRatio: 2.94,
        child: Image.asset(
          'assets/art/covers/${style.name}-logo.webp',
          fit: BoxFit.contain,
          semanticLabel: _appTitle,
        ),
      );
      final books = IntrinsicHeight(
        child: Column(
          spacing: spacious ? 16 : 10,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final choice in _Book.values)
              if (_bookChapters(choice).isNotEmpty)
                Expanded(child: _bookEntry(choice, spacious: spacious)),
          ],
        ),
      );
      final settings = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            style: _homeActionLayout,
            onPressed: _settings,
            icon: const Icon(Icons.settings_outlined),
            label: const Text('Settings'),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: GameAboutButton(title: _appTitle, art: art),
          ),
        ],
      );
      final gap = SizedBox(height: spacious ? 28 : 16);
      return Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: space.maxWidth < 340 ? 6 : 24,
            vertical: 14,
          ),
          child: ConstrainedBox(
            key: const ValueKey('home-content'),
            constraints: BoxConstraints(
              maxWidth: split ? 980 : (spacious ? 520 : 400),
            ),
            child: split
                ? Row(
                    children: [
                      Expanded(child: Column(children: [logo, gap, settings])),
                      SizedBox(width: space.maxWidth * .055),
                      Expanded(child: books),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [logo, gap, books, gap, settings],
                  ),
          ),
        ),
      );
    },
  );

  Widget _settingsScreen(
    BuildContext context,
    StateSetter refresh, {
    required String? focusId,
  }) {
    final scene = art;
    final scrollTabs = MediaQuery.textScalerOf(context).scale(14) > 18;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: scene.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: scene.dialogPaper,
        body: SafeArea(
          minimum: _balancedInsets(context),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 20, 4),
                    child: Row(
                      children: [
                        BackButton(
                          color: scene.ink,
                          style: ButtonStyle(
                            // Align the arrow with each edition's title font.
                            padding: WidgetStatePropertyAll(
                              scene.parade
                                  ? const EdgeInsets.fromLTRB(8, 10, 8, 6)
                                  : const EdgeInsets.fromLTRB(8, 11, 8, 5),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text('Settings', style: _heading(34)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  TabBar(
                    isScrollable: scrollTabs,
                    tabAlignment: scrollTabs
                        ? TabAlignment.start
                        : TabAlignment.fill,
                    labelPadding: EdgeInsets.symmetric(
                      horizontal: scrollTabs ? 12 : 4,
                    ),
                    labelColor: scene.ink,
                    unselectedLabelColor: scene.ink.withValues(alpha: .75),
                    indicatorColor: scene.ink,
                    dividerColor: scene.ink.withValues(alpha: .25),
                    labelStyle: TextStyle(
                      fontFamily: scene.headingFont,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                    tabs: [
                      const Tab(text: 'General'),
                      const Tab(text: 'Music'),
                      if (_hasCollection) const Tab(text: 'Achievements'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _generalSettings(context, refresh),
                        ListView(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                          children: [
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Play chapter music'),
                              value: _musicOn,
                              onChanged: (enabled) {
                                refresh(() {
                                  widget.settings.setBool(_musicKey, enabled);
                                });
                                _syncMusic();
                              },
                            ),
                          ],
                        ),
                        if (_hasCollection)
                          AchievementCollection(
                            entries: _achievements,
                            scene: scene,
                            focusId: focusId,
                            position: _achievementPosition,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _generalSettings(BuildContext context, StateSetter refresh) =>
      ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Text('Play style'),
          const SizedBox(height: 8),
          _styleChoices(
            initial: false,
            onSelect: (option) async {
              final change = _selectStyle(option);
              refresh(() {});
              await change;
              if (context.mounted) refresh(() {});
            },
          ),
          const SizedBox(height: 10),
          const Text('Play speed (Classic and Challenge)'),
          const SizedBox(height: 8),
          Row(
            spacing: 6,
            children: [
              for (final (i, speed) in speeds.indexed)
                Expanded(
                  flex: speed.flex,
                  child: ChoiceChip(
                    showCheckmark: false,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                    label: SizedBox(
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(speed.label),
                      ),
                    ),
                    selected: pace == i,
                    onSelected: (_) {
                      refresh(() => pace = i);
                      widget.settings.setInt('pace', i);
                    },
                  ),
                ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sound effects'),
            value: _soundOn,
            onChanged: (enabled) {
              _setSoundEnabled(enabled);
              refresh(() {});
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Haptics'),
            value: _hapticsOn,
            onChanged: (enabled) {
              widget.settings.setBool(_hapticsKey, enabled);
              if (enabled) HapticFeedback.selectionClick();
              refresh(() {});
            },
          ),
        ],
      );

  Widget _zenCardHeading(
    String title,
    SceneArt scene,
    TextStyle heading, {
    bool singleLine = false,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: _cardTitle(title, heading, singleLine: singleLine),
          ),
        ),
        Image.asset(
          scene.zenEmblem,
          width: 68,
          height: 64,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
      ],
    ),
  );

  Future<void> _showHelp() => showDialog<void>(
    context: context,
    builder: (_) => Theme(
      data: _theme,
      child: BoardHelp(art: art, level: level, chapters: widget.chapters),
    ),
  );

  Widget _paused() {
    final edge = art.parade ? SundayInkPaint.ink : art.ink;
    final paper = art.parade ? const Color(0xfffff8e9) : art.paper;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(art.parade ? 8 : 16),
    );
    Widget button(
      String label,
      VoidCallback onPressed, {
      bool primary = false,
    }) => Expanded(
      child: OutlinedButton(
        style: gameActionStyle(art, primary: primary, horizontalPadding: 4),
        onPressed: onPressed,
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
      ),
    );
    final actions = [
      ('Home', Icons.home_outlined, _home),
      (
        'Book',
        Icons.menu_book_outlined,
        () => _browseFromLevel(_Page.chapters),
      ),
      ('Chapter', Icons.bookmark_outline, () => _browseFromLevel(_Page.levels)),
      ('Help', Icons.help_outline, _showHelp),
      ('Settings', Icons.settings_outlined, _settings),
    ];
    return _menu(
      Material(
        key: const ValueKey('pause-card'),
        color: paper,
        shape: shape.copyWith(
          side: BorderSide(color: edge, width: art.parade ? 3 : 1),
        ),
        borderOnForeground: true,
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (art.parade)
              _SundayInkBanner(
                title: 'Paused',
                paper: art.paper,
                heading: _heading(38),
                illustration: art.setting == null
                    ? 'assets/art/covers/pocket.webp'
                    : art.detailArt,
              )
            else
              _zenCardHeading('Paused', art, _heading(38)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(levelTitle, style: _heading(24)),
                  const SizedBox(height: 3),
                  Text(
                    objective,
                    style: TextStyle(
                      color: art.ink,
                      fontSize: LevelCaption.objectiveFontSize,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _starTargets(art, level, stars(level)),
                  if (_currentDiscovery case final discovery?)
                    _achievementAction(discovery),
                  const SizedBox(height: 12),
                  Row(
                    spacing: 6,
                    children: [
                      button('Resume', _resume, primary: true),
                      button(
                        'Restart',
                        () => _playLevel(chapterIndex, levelIndex),
                      ),
                      PlayIconButton(
                        art: art,
                        label: 'Reset level stars',
                        icon: Icons.delete_outline,
                        onPressed: _confirmStarReset,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Color.lerp(paper, edge, .05),
                border: Border(
                  top: BorderSide(color: edge, width: art.parade ? 2 : 1),
                ),
              ),
              child: SizedBox(
                height: 50,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (label, icon, action) in actions)
                      Expanded(
                        child: PlayIconButton(
                          art: art,
                          label: label,
                          onPressed: action,
                          icon: icon,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _botanicalZen => !art.parade && art.setting != null;

  bool get _portraitBackdrop =>
      !art.parade &&
      art.setting == null &&
      MediaQuery.sizeOf(context).aspectRatio < .64;

  String get _backdropAsset => _portraitBackdrop
      ? 'assets/art/backdrops/zen-${art.chapter}-portrait.webp'
      : art.backdrop;

  Widget _scenery() {
    if (art.setting != null) {
      // Keep each clock in view when the portrait plate is cropped on a tablet.
      final alignment = art.insane
          ? const Alignment(0, -.55)
          : art.parade
          ? Alignment.bottomCenter
          : switch (art.chapter) {
              'timed-stones' => Alignment.topLeft,
              'timed-terrace' ||
              'timed-channels' ||
              'timed-daybreak' => Alignment.topRight,
              'timed-pond' => Alignment.topCenter,
              'timed-crossing' => Alignment.bottomRight,
              _ => Alignment.bottomCenter,
            };
      final plate = Image.asset(
        art.backdrop,
        fit: BoxFit.cover,
        alignment: alignment,
        gaplessPlayback: true,
        excludeFromSemantics: true,
      );
      if (!_botanicalZen) return plate;

      // Landscape puts the labels beside the course, near the middle of the plate.
      final landscape =
          MediaQuery.orientationOf(context) == Orientation.landscape;
      return ColoredBox(
        color: art.paper,
        child: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 300),
          switchInCurve: Curves.easeInOut,
          switchOutCurve: Curves.easeInOut,
          child: SizedBox.expand(
            key: ValueKey(art.backdrop),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: art.insane ? Alignment.topCenter : Alignment.topRight,
                  end: art.insane
                      ? Alignment.bottomCenter
                      : Alignment.bottomLeft,
                  stops: art.insane ? const [0, .40, .73, 1] : null,
                  colors: art.insane
                      ? [
                          art.paper.withValues(alpha: .57),
                          art.paper.withValues(alpha: landscape ? .63 : .38),
                          art.paper.withValues(alpha: .57),
                          art.paper.withValues(alpha: .66),
                        ]
                      : [
                          art.paper.withValues(
                            alpha: art.studio ? (art.dark ? .78 : .70) : .60,
                          ),
                          art.paper.withValues(
                            alpha: art.studio ? (art.dark ? .78 : .75) : .72,
                          ),
                          art.paper.withValues(alpha: .80),
                        ],
                ),
              ),
              child: plate,
            ),
          ),
        ),
      );
    }
    final asset = _backdropAsset;
    final wideWindow = MediaQuery.sizeOf(context).width >= 500;
    if (art.parade || page != _Page.play || wideWindow) {
      return Image.asset(
        asset,
        fit: BoxFit.cover,
        alignment: art.parade ? Alignment.bottomLeft : Alignment.bottomCenter,
        excludeFromSemantics: true,
        gaplessPlayback: true,
      );
    }
    // The plates have printed shapes and painted shores on opposite edges.
    // Fit those edges at the same scale and resize the quiet paper between them.
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (size.isEmpty) return const SizedBox.shrink();
        const width = 506.0;
        final height = width / size.aspectRatio;
        final sourceHeight = _portraitBackdrop ? width * 2 : width;
        final edge = min(sourceHeight * .32, height * .35);
        return FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: width,
            height: height,
            child: Image.asset(
              asset,
              fit: BoxFit.fill,
              centerSlice: Rect.fromLTRB(0, edge, width, sourceHeight - edge),
              excludeFromSemantics: true,
            ),
          ),
        );
      },
    );
  }

  // A narrow paper edge keeps small type legible where a printed line passes
  // behind a label. The surrounding illustration stays visible.
  List<Shadow> get _paperEdge => [
    for (final dx in [-1.0, 1.0])
      for (final dy in [-.8, .8])
        Shadow(offset: Offset(dx, dy), blurRadius: 1.5, color: art.paper),
  ];

  Widget _footerWash() => Positioned.fill(
    child: IgnorePointer(
      child: FittedBox(
        fit: BoxFit.fill,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: [
                art.paper.withValues(alpha: .84),
                art.paper.withValues(alpha: .60),
                art.paper.withValues(alpha: 0),
              ],
              stops: const [0, .52, 1],
            ),
          ),
          // Stretch the wash into an ellipse with transparent edges.
          child: const SizedBox.square(dimension: 100),
        ),
      ),
    ),
  );

  static const _playFooterInset = 6.0;

  Widget _zenFooter(
    Widget status,
    Widget stars,
    Widget controls,
    double width,
  ) {
    // Leave room for the tap count and score beside the two navigation columns.
    final scoreWidth = level.insane ? 186.0 : 144.0;
    final availableArtWidth = max(
      0.0,
      width - 2 * PlayIconButton.extent - 4 * _playFooterInset - scoreWidth,
    );
    final illustrationWidth = min(availableArtWidth, min(128.0, width * .285));
    final scaler = MediaQuery.textScalerOf(context);
    final animal = Image.asset(
      art.zenEmblem,
      width: illustrationWidth,
      height: 118,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    final animate =
        running &&
        !MediaQuery.disableAnimationsOf(context) &&
        run.beat < beatsPerSecond;
    return Stack(
      alignment: Alignment.center,
      children: [
        if (!_botanicalZen) _footerWash(),
        // The open paper around the controls is also a play target.
        Positioned.fill(
          child: ExcludeSemantics(child: _playInput(const SizedBox.expand())),
        ),
        Row(
          children: [
            const SizedBox(width: _playFooterInset),
            IgnorePointer(
              key: const ValueKey('zen-footer-illustration'),
              child: animate
                  ? ValueListenableBuilder<double>(
                      valueListenable: fraction,
                      child: animal,
                      builder: (context, f, child) {
                        final t = ((run.beat + f) / (beatsPerSecond * .8))
                            .clamp(0.0, 1.0);
                        final pulse = sin(pi * t);
                        final offset = switch (art.chapter) {
                          'glass' ||
                          'color' ||
                          'swivel' => Offset(2 * pulse, -4 * pulse),
                          'traffic' => Offset(4 * pulse, 0),
                          _ => Offset.zero,
                        };
                        return Transform.translate(
                          offset: offset,
                          child: Transform.rotate(
                            angle: .035 * pulse,
                            alignment: Alignment.bottomLeft,
                            child: child,
                          ),
                        );
                      },
                    )
                  : animal,
            ),
            // Match the controls' leading inset to center the score between them.
            const SizedBox(width: _playFooterInset),
            Expanded(
              child: SingleChildScrollView(
                primary: false,
                hitTestBehavior: HitTestBehavior.deferToChild,
                child: Column(
                  children: [
                    IgnorePointer(
                      child: SizedBox(
                        width: double.infinity,
                        height: scaler.scale(16),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text.rich(
                            smallCaps(
                              '$chapterName  ·  ${levelIndex + 1}/${chapter.levels.length}',
                              11,
                            ),
                            semanticsLabel:
                                '$chapterName, level ${levelIndex + 1} of ${chapter.levels.length}',
                            maxLines: 1,
                            style: TextStyle(
                              color: art.ink,
                              fontSize: 11,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    IgnorePointer(
                      child: SizedBox(
                        width: double.infinity,
                        height: scaler.scale(34),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            levelTitle,
                            maxLines: 1,
                            softWrap: false,
                            style: _heading(26),
                          ),
                        ),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: scaler.scale(scoreWidth),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 6,
                        children: [
                          Flexible(
                            child: IgnorePointer(
                              child: DefaultTextStyle.merge(
                                style: const TextStyle(fontSize: 13),
                                child: status,
                              ),
                            ),
                          ),
                          Flexible(flex: level.insane ? 2 : 1, child: stars),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            controls,
          ],
        ),
      ],
    );
  }

  void _clearPlayPointer() {
    _previewTimer?.cancel();
    _previewTimer = null;
    _launchOrigin = null;
    _previewingArt = false;
    pointer = null;
  }

  void _showArtPreview() {
    if (!_foreground || page != _Page.play || !_waitingToLaunch) return;
    setState(() => _previewingArt = true);
  }

  Widget _playInput(Widget child) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (event) {
      if (pointer != null || !_foreground) return;
      pointer = event.pointer;
      if (_waitingToLaunch) {
        _launchOrigin = event.position;
        _previewTimer = Timer(kLongPressTimeout, _showArtPreview);
      } else {
        _press();
      }
    },
    child: child,
  );

  void _endPlayPointer(int id, {bool canceled = false}) {
    if (id != pointer) return;
    final launch = !canceled && !_previewingArt && _launchOrigin != null;
    if (_previewingArt) {
      setState(_clearPlayPointer);
    } else {
      _clearPlayPointer();
      if (launch) _press();
    }
  }

  Widget _artPreviewSurface(Widget board) => Listener(
    onPointerUp: (event) => _endPlayPointer(event.pointer),
    onPointerCancel: (event) => _endPlayPointer(event.pointer, canceled: true),
    onPointerMove: (event) {
      final origin = _launchOrigin;
      if (event.pointer == pointer &&
          origin != null &&
          !_previewingArt &&
          (event.position - origin).distance > kTouchSlop) {
        _clearPlayPointer();
      }
    },
    child: _previewingArt
        ? Semantics(
            button: true,
            label: '$chapterName artwork',
            onTapHint: 'return to the board',
            onTap: () => setState(_clearPlayPointer),
            child: ColoredBox(
              color: art.paper,
              child: SizedBox.expand(
                child: Image.asset(
                  _backdropAsset,
                  fit: art.parade ? BoxFit.contain : BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          )
        : board,
  );

  Widget _playScreen() {
    final waitingToLaunch = _waitingToLaunch;
    final lesson = waitingToLaunch ? launchLesson : null;
    final collisionMessage = switch (run.collision) {
      Collision.trail => 'You crossed your own trail',
      Collision.sweeper => 'Hit a sweeper',
      Collision.furnace => art.parade ? 'Vent fired' : 'The poppy opened',
      Collision.puncture =>
        level.timed
            ? 'Hit the ${art.setting!.timedObstacles!.spikes}'
            : art.parade
            ? 'A crystal pierced the blip'
            : 'A needle pierced the bead',
      Collision.beam =>
        art.parade ? 'Caught in the pulse' : 'Caught on the ink line',
      Collision.gap =>
        art.parade ? 'Fell through the ice' : 'Fell through torn paper',
      null => null,
    };
    final statusStyle = TextStyle(color: art.ink, fontWeight: FontWeight.w700);
    final status = level.timed
        ? ValueListenableBuilder<double>(
            valueListenable: fraction,
            builder: (context, _, _) => Text(
              elapsedLabel,
              textAlign: TextAlign.center,
              style: statusStyle,
            ),
          )
        : Text(
            level.insane
                ? '${run.balls.where((ball) => ball.docked).length}/${level.starts.length} docked'
                : run.taps == 0
                ? 'No taps'
                : 'Tap ${run.taps}',
            textAlign: TextAlign.center,
            style: statusStyle,
          );
    Widget starButton([Widget? parLabel]) => LevelStars(
      parLabel: parLabel,
      level: level,
      mask: stars(level),
      art: art,
      onPause: _pause,
      doublePace: _doubleTimedPace,
    );
    final header = PlayHeader(
      art: art,
      buildStars: art.parade ? starButton : null,
      chapter: chapterName,
      number: levelIndex + 1,
      total: chapter.levels.length,
      par: level.par,
      timed: level.timed,
      doublePace: _doubleTimedPace,
      ballCount: level.insane ? level.starts.length : null,
      title: levelTitle,
      goal: objective,
      titleStyle: _heading(27),
    );
    final industrialWash = art.parade && art.setting != null
        ? BoxDecoration(
            gradient: LinearGradient(
              colors: [
                for (final opacity in const [.30, .73, .84, .73, .30])
                  art.paper.withValues(alpha: opacity),
              ],
              stops: const [0, .12, .50, .88, 1],
            ),
          )
        : null;
    final tutorial = lesson != null || awaitingTutorialFlip;
    final prompt = tutorial
        ? TutorialBubble(
            art: art,
            launching: waitingToLaunch,
            multiBall: level.insane,
            alignment: _obstacleLessonAlignment,
            showActionHint: !level.insane || level.tutorialId != null,
            showArtworkHint:
                waitingToLaunch &&
                book == _Book.classic &&
                chapterIndex == 0 &&
                levelIndex == 0,
            singleMirror: level.mirrors.length == 1,
            lesson: _hasFlipLesson
                ? (awaitingTutorialFlip
                      ? (art.parade ? level.tutorial : level.zenTutorial)
                      : null)
                : lesson,
          )
        : waitingToLaunch || collisionMessage != null
        ? Text(
            collisionMessage ?? (level.insane ? 'Ready' : 'Tap to launch'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: art.ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          )
        : null;
    Widget playArea({bool wide = false}) => Semantics(
      button: true,
      label: running
          ? 'Flip linked mirrors'
          : level.insane
          ? 'Launch all balls'
          : 'Launch light',
      onTap: _press,
      onLongPress: waitingToLaunch ? _showArtPreview : null,
      onLongPressHint: waitingToLaunch ? 'show the artwork' : null,
      child: _playInput(
        DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border.all(
              color: _botanicalZen ? art.ink.withValues(alpha: .34) : art.ink,
              width: _botanicalZen ? 1 : (art.parade ? 3 : 1.5),
            ),
          ),
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (industrialWash != null)
                  DecoratedBox(decoration: industrialWash),
                ValueListenableBuilder<double>(
                  valueListenable: fraction,
                  builder: (context, f, _) => GameBoard(
                    history: recentBeats,
                    exitDrop: exitDrop,
                    waitingToLaunch: waitingToLaunch,
                    route: route,
                    fraction: showMirrorContact ? 0 : f,
                    art: art,
                    flipAge: MediaQuery.disableAnimationsOf(context)
                        ? double.infinity
                        : run.beat + f - lastFlip,
                  ),
                ),
                if (prompt != null && (!wide || !tutorial))
                  if (tutorial)
                    prompt
                  else
                    Positioned(left: 8, right: 8, bottom: 10, child: prompt),
              ],
            ),
          ),
        ),
      ),
    );
    List<Widget> navigation({bool large = false}) => [
      for (final (label, icon, action) in [
        ('Home', Icons.home_outlined, _home),
        (
          'Book',
          Icons.menu_book_outlined,
          () => _browseFromLevel(_Page.chapters),
        ),
        (
          'Chapter',
          Icons.bookmark_outline,
          () => _browseFromLevel(_Page.levels),
        ),
        ('Pause', art.parade ? Icons.pause_rounded : Icons.pause, _pause),
      ])
        PlayIconButton(
          art: art,
          label: label,
          icon: icon,
          onPressed: action,
          large: large,
        ),
    ];
    PlayIconButton paceButton({bool large = false}) => PlayIconButton.text(
      large: large,
      art: art,
      label: 'Double speed',
      text: '2×',
      selected: _doubleTimedPace,
      onPressed: run.won ? null : _changeTimedPace,
    );
    final zenPaceControl = level.timed && !art.parade;
    final controls = Padding(
      padding: const EdgeInsets.symmetric(horizontal: _playFooterInset),
      child: art.parade
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [...navigation(), if (level.timed) paceButton()],
            )
          : SizedBox(
              width: 2 * PlayIconButton.extent,
              child: Wrap(children: navigation()),
            ),
    );
    final playHeader = art.parade
        ? Stack(
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: _playInput(const SizedBox.expand()),
                ),
              ),
              header,
            ],
          )
        : zenPaceControl
        ? Row(
            children: [
              _playInput(
                const SizedBox.square(dimension: PlayIconButton.extent),
              ),
              Expanded(child: _playInput(header)),
              paceButton(),
            ],
          )
        : _playInput(header);
    final footer = art.parade
        ? Row(
            children: [
              controls,
              Expanded(
                child: _playInput(
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: SizedBox(
                      height: PlayIconButton.extent,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: DefaultTextStyle.merge(
                          style: const TextStyle(fontSize: 17),
                          child: status,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
        : LayoutBuilder(
            builder: (context, space) =>
                _zenFooter(status, starButton(), controls, space.maxWidth),
          );
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    // Match the board painter's translucent paper underneath the same gradient.
    final controlsWash = industrialWash == null
        ? null
        : IgnorePointer(
            child: ColoredBox(
              color: art.paper.withValues(alpha: .30),
              child: DecoratedBox(decoration: industrialWash),
            ),
          );
    return LayoutBuilder(
      builder: (context, space) {
        final fullHeightWidth = BoardViewport.fittedWidth(
          space.biggest,
          level,
          squareCells: true,
        );
        // Keep the gutter on the display midpoint, including when the safe
        // inset changes sides. Scale both axes of the course together.
        final gap = space.maxWidth >= 680 ? 40.0 : 24.0;
        final half = (space.maxWidth - gap) / 2;
        final courseWidth = min(fullHeightWidth, half);
        final sideWidth = min(
          max(320.0, courseWidth),
          space.maxWidth - courseWidth - gap,
        );
        if (space.maxWidth > space.maxHeight &&
            courseWidth > 0 &&
            sideWidth >= 320) {
          // Anchor the lesson to the inside edge of the companion. Only
          // the two panes determine the layout, even while a tip is visible.
          final seam = (space.maxWidth + courseWidth - sideWidth) / 2;
          // Leave the illustration clear and give the action a full line
          // even in a short, floating tablet window.
          final tipWidth = space.maxHeight < 490
              ? sideWidth
              : min(420.0, sideWidth * .81);
          return Stack(
            alignment: Alignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: courseWidth,
                    height: space.maxHeight * (courseWidth / fullHeightWidth),
                    child: playArea(wide: true),
                  ),
                  SizedBox(width: gap),
                  SizedBox(
                    width: sideWidth,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Center(
                        heightFactor: 1,
                        child: CompanionPanel(
                          art: art,
                          chapter: chapterName,
                          number: levelIndex + 1,
                          total: chapter.levels.length,
                          title: levelTitle,
                          goal: objective,
                          level: level,
                          earned: stars(level),
                          onPause: _pause,
                          playSurface: _playInput(const SizedBox.expand()),
                          status: DefaultTextStyle.merge(
                            style: const TextStyle(fontSize: 19),
                            child: status,
                          ),
                          controls: [
                            ...navigation(large: true),
                            if (level.timed) paceButton(large: true),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (tutorial && prompt != null)
                Positioned(
                  left: seam + (gap - tipWidth) / 2,
                  width: tipWidth,
                  // Keep the longer Challenge text above the chapter label.
                  top: level.insane
                      ? max(2.0, (space.maxHeight - 600) * .16)
                      : space.maxHeight * .08,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: space.maxHeight * .58,
                    ),
                    child: _playInput(prompt),
                  ),
                ),
            ],
          );
        }
        // Leave room for the objective and the illustrated footer.
        final goalWidth =
            space.maxWidth - (zenPaceControl ? 2 * PlayIconButton.extent : 0);
        final goalHeight = max(
          zenPaceControl ? PlayIconButton.extent : 0.0,
          min(
            PlayHeader.zenOpeningHeight(
              context,
              chapters.first.levels.first.zenGoal,
              goalWidth,
            ),
            space.maxHeight * .25,
          ),
        );
        final navigationHeight = min(
          3 * PlayIconButton.extent,
          space.maxHeight * .5,
        );
        final boardHeight = space.maxHeight - navigationHeight - goalHeight;
        final footerHeight = art.parade
            ? min(PlayIconButton.extent, navigationHeight)
            : navigationHeight;
        final headerHeight = goalHeight + (navigationHeight - footerHeight);
        final squareCells = MediaQuery.sizeOf(context).width >= 500;
        final boardWidth = BoardViewport.fittedWidth(
          Size(space.maxWidth, boardHeight),
          level,
          squareCells: squareCells,
        );
        final bandWidth = space.maxWidth >= 500
            ? min(space.maxWidth, max(art.parade ? 320.0 : 480.0, boardWidth))
            : space.maxWidth;
        Widget band(double height, Widget child) => SizedBox(
          height: height,
          width: bandWidth,
          child: Align(
            child: SingleChildScrollView(
              primary: false,
              hitTestBehavior: HitTestBehavior.deferToChild,
              child: SizedBox(width: bandWidth, child: child),
            ),
          ),
        );
        final column = Column(
          children: [
            if (art.parade)
              band(headerHeight, playHeader)
            else
              SizedBox(
                height: headerHeight,
                width: bandWidth,
                child: playHeader,
              ),
            Expanded(
              child: SizedBox(width: boardWidth, child: playArea()),
            ),
            if (!art.parade && footerHeight >= 3 * PlayIconButton.extent)
              SizedBox(height: footerHeight, width: bandWidth, child: footer)
            else
              band(footerHeight, footer),
          ],
        );
        if (controlsWash == null) return column;
        // Carry the print below the buttons through the bottom safe area.
        return Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            Positioned(
              width: bandWidth,
              height: footerHeight + bottomInset,
              bottom: -bottomInset,
              child: controlsWash,
            ),
            column,
          ],
        );
      },
    );
  }

  // Mirror the larger safe inset on the opposite edge where space permits.
  // Keep small split windows playable even when the system occupies one side.
  EdgeInsets _balancedInsets(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final insets = MediaQuery.paddingOf(context);
    return EdgeInsets.symmetric(
      horizontal: min(
        max(insets.left, insets.right),
        max(0, (size.width - 298) / 2),
      ),
      vertical: min(
        max(insets.top, insets.bottom),
        max(0, (size.height - 520) / 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = switch (page) {
      _Page.styles => _menu(
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_appTitle, style: _heading(42)),
            const SizedBox(height: 3),
            const Text('Choose your play style'),
            const SizedBox(height: 22),
            _styleChoices(initial: true, onSelect: _selectStyle),
          ],
        ),
      ),
      _Page.home => _homeScreen(),
      _Page.chapters || _Page.levels => GroupBrowser(
        chapters: chapters,
        initialIndex: page == _Page.chapters
            ? browsingChapter
            : _initialLevelIndex(browsingChapter),
        bookName: _bookName(book),
        selectedGroup: page == _Page.levels ? browsingChapter : null,
        art: art,
        backLabel: page == _Page.levels
            ? 'Book'
            : chaptersOrigin == _Page.pause
            ? 'Paused'
            : 'Home',
        onBack: _back,
        onHome: page == _Page.levels || chaptersOrigin == _Page.pause
            ? _home
            : null,
        stars: stars,
        onGroup: (index) => setState(() {
          browsingChapter = index;
          page = _Page.levels;
        }),
        isUnlocked: _isUnlocked,
        onLevel: (index) => _playLevel(browsingChapter, index),
      ),
      _Page.play => DefaultTextStyle.merge(
        style: TextStyle(
          shadows: !art.parade && art.insane ? const [] : _paperEdge,
        ),
        child: _playScreen(),
      ),
      _Page.pause => _paused(),
    };
    return Theme(
      data: _theme,
      child: PopScope(
        canPop: page == _Page.home || page == _Page.styles,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: art.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: Scaffold(
            body: _artPreviewSurface(
              Stack(
                fit: StackFit.expand,
                children: [
                  _scenery(),
                  if (art.parade &&
                      (page == _Page.chapters || page == _Page.levels))
                    const ColoredBox(color: Color(0xccfff8e9)),
                  if (page == _Page.play)
                    ExcludeSemantics(
                      child: _playInput(const SizedBox.expand()),
                    ),
                  SafeArea(
                    minimum: _balancedInsets(context),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: page == _Page.play || page == _Page.home
                              ? double.infinity
                              : 640,
                        ),
                        child: Focus(
                          autofocus: true,
                          onKeyEvent: page == _Page.play ? _key : null,
                          child: content,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _cardTitle(String title, TextStyle style, {required bool singleLine}) {
  if (!singleLine) return Text(title, style: style);
  return FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(title, style: style, maxLines: 1, softWrap: false),
  );
}

class _SundayInkBanner extends StatelessWidget {
  const _SundayInkBanner({
    required this.title,
    required this.paper,
    required this.heading,
    required this.illustration,
  });
  final String title, illustration;
  final Color paper;
  final TextStyle heading;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const inset = 22.0;
      final panel = constraints.maxWidth / 3;
      final showPanel =
          constraints.maxWidth - panel - inset * 2 >=
          MediaQuery.textScalerOf(context).scale(38) * 3.2;
      return DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: SundayInkPaint.ink, width: 2),
          ),
        ),
        child: ColoredBox(
          color: paper,
          child: Stack(
            children: [
              Container(
                alignment: Alignment.centerLeft,
                constraints: const BoxConstraints(minHeight: 96),
                padding: EdgeInsets.fromLTRB(
                  inset,
                  16,
                  inset + (showPanel ? panel : 0),
                  16,
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: heading.copyWith(
                      fontSize: 38,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),
              if (showPanel)
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: panel,
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: const BoxDecoration(
                      border: Border(
                        left: BorderSide(color: SundayInkPaint.ink, width: 2),
                      ),
                    ),
                    child: Image.asset(
                      illustration,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -.35),
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _ChallengeStar extends StatelessWidget {
  const _ChallengeStar({
    required this.scene,
    required this.label,
    required this.earned,
    required this.revealIndex,
  });
  final SceneArt scene;
  final String label;
  final bool earned;
  final int revealIndex;

  Widget _inkStar(double fill) => CustomPaint(
    size: const Size.square(46),
    painter: SundayInkStarPainter(fill),
  );

  Widget _icon(bool filled) => scene.parade
      ? _inkStar(filled ? 1 : 0)
      : Icon(
          filled ? Icons.star_rounded : Icons.star_border_rounded,
          size: 42,
          color: filled ? scene.amber : scene.ink.withValues(alpha: .60),
        );

  Widget _star(BuildContext context) {
    if (revealIndex < 0) return _icon(earned);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final delayMs = 180 + 150 * revealIndex;
    final revealMs = scene.parade ? 360 : 440;
    final outline = _icon(false);
    return TweenAnimationBuilder<double>(
      duration: reduced
          ? Duration.zero
          : Duration(milliseconds: delayMs + revealMs),
      tween: Tween(begin: -delayMs.toDouble(), end: revealMs.toDouble()),
      child: _icon(true),
      builder: (context, elapsedMs, filled) {
        if (reduced || elapsedMs >= revealMs) return filled!;
        if (elapsedMs <= 0) return outline;
        final t = elapsedMs / revealMs;
        if (scene.parade) {
          final bounce = sin(pi * t);
          return Transform.scale(
            scale: 1 + .12 * bounce * bounce,
            child: _inkStar(
              Curves.easeOut.transform((t / .55).clamp(0.0, 1.0)),
            ),
          );
        }
        final opacity = Curves.easeInOut.transform(t);
        final scale = .84 + .16 * Curves.easeOutCubic.transform(t);
        return Stack(
          alignment: Alignment.center,
          children: [
            Opacity(opacity: 1 - opacity, child: outline),
            Opacity(
              opacity: opacity,
              child: Transform.scale(scale: scale, child: filled),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        '${spellOutSeconds(label)}, ${earned ? "star earned" : "star not earned"}',
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        children: [
          SizedBox.square(dimension: 50, child: Center(child: _star(context))),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: scene.ink,
              fontSize: 14,
              fontWeight: scene.parade ? FontWeight.w600 : null,
            ),
          ),
        ],
      ),
    ),
  );
}
