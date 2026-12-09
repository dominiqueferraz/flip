import 'dart:math' show max;
import 'dart:typed_data';

import '../test/support/book_navigation.dart';

import 'package:beam_blips/main.dart' as game;
import 'package:beam_blips/board.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/chapter_setting.dart';
import 'package:beam_blips/tutorial_bubble.dart';
import 'package:flutter/services.dart'
    show MethodChannel, appBuildName, appBuildNumber, rootBundle;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart'
    show AlertDialog, InkWell, TextButton;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const icons = MethodChannel('beam_blips/app_icon');
  // iOS presents an out-of-app confirmation when the edition changes its icon.
  // Keep the navigation tests in the game when switching editions.
  setUp(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      icons,
      (_) async => null,
    );
  });
  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(icons, null);
  });
  for (final style in ['zen', 'pocket']) {
    testWidgets('Preview chapter artwork before launch in $style', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'playStyle': style});
      await game.main();
      await tester.pumpAndSettle();
      await openSuggestedLevel(tester);
      await tester.pumpAndSettle();

      final board = find.byType(GameBoard);
      final position = tester.getCenter(board);
      final hold = await tester.startGesture(position);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(board, findsNothing);
      expect(find.byTooltip('Pause'), findsNothing);
      expect(find.byType(TutorialBubble), findsNothing);
      final image = tester.widget<Image>(find.byType(Image));
      final portrait =
          style == 'zen' &&
          MediaQuery.sizeOf(tester.element(find.byType(Image))).aspectRatio <
              .64;
      expect(
        (image.image as AssetImage).assetName,
        'assets/art/backdrops/$style-flip${portrait ? '-portrait' : ''}.webp',
      );
      expect(image.fit, style == 'pocket' ? BoxFit.fill : BoxFit.cover);
      expect(
        tester.getRect(find.byType(Image)),
        Offset.zero & (tester.view.physicalSize / tester.view.devicePixelRatio),
      );
      expect(image.centerSlice, isNull);
      expect(image.color, isNull);

      await hold.up();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Pause'), findsOneWidget);
      expect(find.text('Hold to view artwork'), findsOneWidget);
      expect(tester.widget<GameBoard>(board).waitingToLaunch, isTrue);

      final canceled = await tester.startGesture(position);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(board, findsNothing);
      await canceled.cancel();
      await tester.pumpAndSettle();
      expect(tester.widget<GameBoard>(board).waitingToLaunch, isTrue);
      await tester.tap(board);
      await tester.pump();
      expect(tester.widget<GameBoard>(board).waitingToLaunch, isFalse);
    });
  }
  testWidgets('About shows the edition, build and bundled licenses', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'playStyle': 'zen'});
    await game.main();
    await tester.pumpAndSettle();

    Future<void> tapLabel(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    for (final edition in ['Zen', 'Sunday Ink']) {
      if (edition == 'Sunday Ink') {
        await tapLabel('Settings');
        await tapLabel(edition);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
      }
      final about = find.widgetWithText(TextButton, 'About');
      await tester.ensureVisible(about);
      final settings = tester.getRect(find.text('Settings'));
      expect(tester.getRect(about).top, greaterThan(settings.bottom));
      expect(tester.getRect(about).left, greaterThan(settings.right));
      await tapLabel('About');
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining(edition),
        ),
        findsOneWidget,
      );
      expect(appBuildName, isNotNull);
      expect(appBuildNumber, isNotNull);
      expect(
        find.text('Version $appBuildName (build $appBuildNumber)'),
        findsOneWidget,
      );
      if (edition == 'Zen') {
        await tapLabel('View licenses');
        final title = find.text('Licenses');
        final credit = find.text('Powered by Flutter');
        expect(tester.widget<Text>(title).style?.fontWeight, FontWeight.bold);
        expect(
          tester.getRect(credit).top,
          closeTo(tester.getRect(title).bottom, 1),
        );
        expect(find.text('Beam Blips'), findsNothing);
        expect(find.textContaining('Version '), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      await tapLabel('Close');
      expect(find.text('Settings'), findsOneWidget);
    }
  });
  testWidgets('Chapter scores switch, loop and resume on the same voice', (
    tester,
  ) async {
    final catalog = await loadCatalog(rootBundle.loadString);
    SharedPreferences.setMockInitialValues({
      'playStyle': 'zen',
      'sound.zen': false,
      'campaign.unlocksBeforeReorder': [
        for (final chapter in catalog.skip(1)) chapter.levels.first.id,
      ],
    });
    await game.main();
    await tester.pumpAndSettle();
    final engine = SoLoud.instance;
    Future<AudioSource> track(String file) async {
      for (var i = 0; i < 60; i++) {
        final source = engine.activeSounds
            .where((s) => s.soundPath.endsWith(file))
            .firstOrNull;
        if (source != null && source.handles.isNotEmpty) return source;
        await tester.pump(const Duration(milliseconds: 100));
      }
      throw StateError('Track did not start: $file');
    }

    Future<void> verifyLoop(AudioSource source) async {
      final voice = source.handles.single;
      final duration = engine.getLength(source);
      expect(duration, const Duration(minutes: 1));
      expect(engine.getLooping(voice), isTrue);
      await tester.pump(const Duration(milliseconds: 350));
      engine.seek(voice, duration - const Duration(milliseconds: 300));
      // A resetting playhead alone cannot detect silence in the native mixer.
      var frames = 0;
      var quiet = 0;
      var longestQuiet = 0;
      final capture = engine
          .startMixerOutputStream(format: MixerOutputFormat.pcmS16le)
          .listen((chunk) {
            final pcm = ByteData.sublistView(chunk);
            for (var i = 0; i + 3 < pcm.lengthInBytes; i += 4) {
              final l = pcm.getInt16(i, Endian.little);
              final r = pcm.getInt16(i + 2, Endian.little);
              if (l.abs() > 2 || r.abs() > 2) {
                quiet = 0;
              } else if (frames > 0) {
                quiet++;
                if (quiet > longestQuiet) longestQuiet = quiet;
              }
              frames++;
            }
          });
      try {
        await tester.pump(const Duration(milliseconds: 700));
        expect(
          engine.getPosition(voice).inMilliseconds,
          inInclusiveRange(1, 1800),
        );
        expect(engine.getPause(voice), isFalse);
        expect(frames, greaterThan(engine.sampleRate ~/ 2));
        expect(
          longestQuiet,
          lessThan(engine.sampleRate ~/ 50),
          reason: 'Unexpected silence at the wrap of ${source.soundPath}',
        );
      } finally {
        engine.stopMixerOutputStream();
        await capture.cancel();
      }
    }

    await openSuggestedLevel(tester);
    await tester.pumpAndSettle();
    final zen = await track('zen-meadow-after-rain.wav');
    final voice = zen.handles.single;
    await verifyLoop(zen);
    await tester.tap(find.byTooltip('Show star requirements'));
    await tester.pumpAndSettle();
    final dialogPosition = engine.getPosition(voice);
    await tester.pump(const Duration(milliseconds: 350));
    expect(engine.getPause(voice), isFalse);
    expect(engine.getPosition(voice), greaterThan(dialogPosition));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(zen.handles.single, voice);
    expect(engine.getPause(voice), isFalse);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    expect(engine.getPause(voice), isTrue);
    engine.seek(voice, const Duration(seconds: 12));
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    expect(zen.handles.single, voice);
    expect(engine.getPause(voice), isFalse);
    expect(engine.getPosition(voice).inSeconds, inInclusiveRange(12, 14));
    // Capture the music by itself. Test the samples rendered at the end of
    // the ramp: a paused handle and a zero gain can still conceal a hard cut.
    await tester.pump(const Duration(milliseconds: 150));
    final peaks = <int>[];
    final capture = engine
        .startMixerOutputStream(format: MixerOutputFormat.pcmS16le)
        .listen((chunk) {
          final pcm = ByteData.sublistView(chunk);
          for (var i = 0; i + 3 < pcm.lengthInBytes; i += 4) {
            peaks.add(
              max(
                pcm.getInt16(i, Endian.little).abs(),
                pcm.getInt16(i + 2, Endian.little).abs(),
              ),
            );
          }
        });
    try {
      await tester.pump(const Duration(milliseconds: 120));
      final playingVolume = engine.getVolume(voice);
      final start = engine.getPosition(voice);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(engine.getPause(voice), isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 35));
      expect(engine.getVolume(voice), inExclusiveRange(0, playingVolume));
      await Future<void>.delayed(const Duration(milliseconds: 180));
      expect(engine.getPause(voice), isTrue);
      final elapsed = engine.getPosition(voice) - start;
      final last = peaks.lastIndexWhere((sample) => sample > 1);
      final ms = engine.sampleRate ~/ 1000;
      expect(last, greaterThan(50 * ms));
      expect(peaks.length - last, greaterThan(20 * ms));
      final before = peaks.sublist(last - 50 * ms, last - 30 * ms).reduce(max);
      final tail = peaks.sublist(last - ms, last + 1).reduce(max);
      debugPrint(
        'Fade capture: ${elapsed.inMilliseconds} ms to pause, '
        'last PCM peak ${peaks[last]}, last millisecond $tail, earlier $before',
      );
      expect(elapsed.inMilliseconds, inInclusiveRange(65, 135));
      expect(before, greaterThan(40));
      expect(tail, lessThan(before / 8 + 4));
      expect(peaks[last], lessThanOrEqualTo(8));
    } finally {
      engine.stopMixerOutputStream();
      await capture.cancel();
    }
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 500));
    expect(engine.getPause(voice), isFalse);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Music'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play chapter music'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('music.zen'), false);
    await tester.tap(find.text('General'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sunday Ink'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Music'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play chapter music'));
    await tester.pumpAndSettle();
    expect(prefs.getBool('music.pocket'), false);
    await tester.tap(find.text('Play chapter music'));
    await tester.pumpAndSettle();
    expect(prefs.getBool('music.pocket'), true);
    expect(prefs.getBool('music.zen'), false);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    final ink = await track('sunday-ink-short-fuse.wav');
    expect(engine.getPause(voice), isTrue);
    final inkVoice = ink.handles.single;
    await verifyLoop(ink);
    // A quick interruption may end before the fade-out has finished.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 500));
    expect(engine.getPause(inkVoice), isFalse);
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    expect(engine.getPause(inkVoice), isTrue);

    Future<void> tapText(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tapText('Classic');
    await tapText('Glass Shards');
    await tapText('First Crack');
    final glassInk = await track('sunday-ink-under-tonnage.wav');
    final glassInkVoice = glassInk.handles.single;
    expect(engine.getPause(inkVoice), isTrue);
    expect(engine.getPause(glassInkVoice), isFalse);
    await verifyLoop(glassInk);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tapText('Zen');
    await tapText('Music');
    await tapText('Play chapter music');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tapText('Resume');
    final glassZen = await track('zen-window-light.wav');
    final glassZenVoice = glassZen.handles.single;
    expect(engine.getPause(glassInkVoice), isTrue);
    expect(engine.getPause(voice), isTrue);
    expect(engine.getPause(glassZenVoice), isFalse);
    await verifyLoop(glassZen);
    await tester.tap(find.byTooltip('Book'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Color').hitTestable(),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapText('Color');
    await tapText('Tint');
    final colorZen = await track('zen-bent-grass.wav');
    final windVoice = colorZen.handles.single;
    await verifyLoop(colorZen);
    expect(engine.getPause(windVoice), isFalse);
    await tester.pump(const Duration(milliseconds: 350));
    expect(engine.getPause(glassZenVoice), isTrue);
    Future<void> changeEdition(String edition) async {
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tapText(edition);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tapText('Resume');
    }

    await changeEdition('Sunday Ink');
    final colorInk = await track('sunday-ink-redline-proof.wav');
    await verifyLoop(colorInk);
    expect(engine.getPause(windVoice), isTrue);
    await tester.tap(find.byTooltip('Book'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Racing Stripes').hitTestable(),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapText('Racing Stripes');
    await tapText('Gate');
    final trafficInk = await track('sunday-ink-no-shoulder.wav');
    await verifyLoop(trafficInk);
    expect(engine.getPause(colorInk.handles.single), isTrue);
    await changeEdition('Zen');
    final trafficZen = await track('zen-miles-between-words.wav');
    await verifyLoop(trafficZen);
    expect(engine.getPause(trafficInk.handles.single), isTrue);
    for (final (id, zenFile, inkFile) in [
      ('swivel', 'zen-amber-orbit.wav', 'sunday-ink-ratchet-teeth.wav'),
      ('trail', 'zen-blue-distance.wav', 'sunday-ink-hot-pursuit.wav'),
      ('masonry', 'zen-persimmon-light.wav', 'sunday-ink-breach-beat.wav'),
      (
        'fault_lines',
        'zen-between-the-fronds.wav',
        'sunday-ink-phase-slip-club-edit.wav',
      ),
      ('switchboard', 'zen-hollow-stems.wav', 'sunday-ink-crossed-calls.wav'),
      ('freight', 'zen-one-wing-turning.wav', 'sunday-ink-pallet-jack.wav'),
      ('furnace', 'zen-thumbprint.wav', 'sunday-ink-handle-first.wav'),
      (
        'clockwork',
        'zen-the-long-afternoon.wav',
        'sunday-ink-escape-velocity.wav',
      ),
    ]) {
      final chapter = catalog.firstWhere((item) => item.id == id);
      final chapterName = zenSettings[id]?.name ?? chapter.name;
      await tester.tap(find.byTooltip('Book'));
      await tester.pumpAndSettle();
      // The chapter browser restores its offset across edition changes.
      final list = tester.state<ScrollableState>(find.byType(Scrollable).last);
      list.position.jumpTo(list.position.minScrollExtent);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(chapterName).hitTestable(),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tapText(chapterName);
      await tapText(chapter.levels.first.zenTitle);
      final zenScore = await track(zenFile);
      await verifyLoop(zenScore);
      await changeEdition('Sunday Ink');
      final inkScore = await track(inkFile);
      await verifyLoop(inkScore);
      expect(engine.getPause(zenScore.handles.single), isTrue);
      await changeEdition('Zen');
      await tester.pump(const Duration(milliseconds: 350));
      expect(engine.getPause(inkScore.handles.single), isTrue);
      expect(engine.getPause(zenScore.handles.single), isFalse);
    }
    await tester.tap(find.byTooltip('Book'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Flip').hitTestable(),
      -200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapText('Flip');
    await tapText(catalog.first.levels.first.zenTitle);
    await tester.pump(const Duration(milliseconds: 350));
    expect(engine.getPause(glassZenVoice), isTrue);
    expect(engine.getPause(windVoice), isTrue);
    expect(engine.getPause(trafficZen.handles.single), isTrue);
    expect(zen.handles.single, voice);
    expect(engine.getPause(voice), isFalse);
    expect(engine.getPosition(voice), greaterThan(const Duration(seconds: 11)));
  });
  testWidgets('launch reaches the native mixer only when sound is enabled', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'playStyle': 'zen',
      'music.zen': false,
    });
    await game.main();
    await tester.pumpAndSettle();
    final engine = SoLoud.instance;
    expect(engine.isInitialized, isTrue);
    var heard = false;
    final capture = engine
        .startMixerOutputStream(format: MixerOutputFormat.pcmS16le)
        .listen((chunk) {
          final samples = chunk.buffer.asByteData(
            chunk.offsetInBytes,
            chunk.lengthInBytes,
          );
          for (var i = 0; i < chunk.lengthInBytes; i += 2) {
            if (samples.getInt16(i, Endian.little).abs() > 32) heard = true;
          }
        });
    addTearDown(() async {
      engine.stopMixerOutputStream();
      await capture.cancel();
    });
    await openSuggestedLevel(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tap to launch'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(heard, isTrue);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sound effects'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restart'));
    await tester.pumpAndSettle();
    heard = false;
    await tester.tap(find.text('Tap to launch'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(heard, isFalse);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
  });
  testWidgets('play and navigate the bundled catalog on a phone', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await game.main();
    await tester.pumpAndSettle();
    if (find.text('Choose your play style').evaluate().isNotEmpty) {
      await tester.tap(find.text('Sunday Ink'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sunday Ink'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await openSuggestedLevel(tester);
    await tester.pumpAndSettle();
    Future<void> checkStarButton() async {
      await tester.tap(find.byTooltip('Show star requirements'));
      await tester.pumpAndSettle();
      expect(find.text('Finish'), findsOneWidget);
      expect(find.text('Take the pickup'), findsOneWidget);
      expect(find.text('1 tap or fewer'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<GameBoard>(find.byType(GameBoard)).waitingToLaunch,
        isTrue,
      );
    }

    final inkBoard = tester.getSize(find.byType(GameBoard));
    await checkStarButton();
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Classic'), findsOneWidget);
    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    void checkTileRow(String left, String right) {
      Rect tile(String title) => tester.getRect(
        find.ancestor(of: find.text(title), matching: find.byType(InkWell)),
      );
      final first = tile(left), second = tile(right);
      expect(first.size, second.size);
      expect(first.width, closeTo(first.height, .01));
      expect(first.top, second.top);
      expect(second.left, greaterThan(first.right));
    }

    void checkHeader(String title, List<String> destinations) {
      final heading = tester.getRect(find.text(title));
      for (final destination in destinations) {
        final label = find.text(destination);
        final control = label.evaluate().isEmpty
            ? find.byTooltip(destination)
            : label;
        final bounds = tester.getRect(control);
        expect(bounds.left, greaterThan(heading.right));
        expect(bounds.center.dy, closeTo(heading.center.dy, 1));
      }
    }

    checkHeader('Classic', ['Home']);
    checkTileRow('Mint Swoosh', 'Glass Shards');
    await tester.tap(find.text('Mint Swoosh'));
    await tester.pumpAndSettle();
    checkHeader('Mint Swoosh', ['Book', 'Home']);
    checkTileRow('One Tap', 'Corner');
    await tester.tap(find.text('Corner'));
    await tester.pumpAndSettle();
    expect(find.byType(GameBoard), findsNothing);
    await tester.tap(find.text('One Tap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tap to launch'));
    await tester.pump();
    final flipPrompt = find.text('Tap to flip both paddles');
    for (var i = 0; i < 150 && flipPrompt.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final field = find.byType(GameBoard);
    expect(tester.widget<GameBoard>(field).route.first.beat, 7);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.widget<GameBoard>(field).route.first.beat, 7);
    await tester.tap(flipPrompt);
    await tester.pump();
    expect(find.text('Tap 1'), findsOneWidget);
    await tester.tap(find.byTooltip('Book'));
    await tester.pumpAndSettle();
    final paused = find.text('Paused');
    await tester.tap(
      paused.evaluate().isEmpty ? find.byTooltip('Paused') : paused,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('Tap 1'), findsOneWidget);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restart'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(GameBoard)), inkBoard);
    await checkStarButton();
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Classic'), findsOneWidget);
    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    expect(find.text('Cast Off'), findsNothing);
    final heading = find.text('Classic');
    final headingBefore = tester.getRect(heading);
    final list = find.byType(CustomScrollView);
    final scroll = tester
        .state<ScrollableState>(
          find.descendant(of: list, matching: find.byType(Scrollable)),
        )
        .position;
    if (scroll.maxScrollExtent > 0) {
      await tester.drag(list, const Offset(0, -150));
      await tester.pumpAndSettle();
      expect(scroll.pixels, greaterThan(0));
      expect(tester.getRect(heading), headingBefore);
    }
    await tester.scrollUntilVisible(
      find.text('Trail'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Trail'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Cast Off').hitTestable(),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Cast Off'));
    await tester.pumpAndSettle();
    expect(find.text('Tap to launch'), findsNothing);
    expect(find.text('Cast Off'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Locked')), findsWidgets);
    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();
    expect(find.text('Cast Off'), findsNothing);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Classic'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'a style change on a new board keeps its position and changes its setting',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'playStyle': 'pocket',
        'stars.trail-20': 1,
      });
      final catalog = await loadCatalog(rootBundle.loadString);
      final first = catalog.firstWhere((c) => c.id == 'masonry').levels.first;
      await game.main();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Classic'));
      await tester.pumpAndSettle();
      final group = find.text(sundaySettings['masonry']!.name);
      await tester.scrollUntilVisible(
        group.hitTestable(),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(group);
      await tester.pumpAndSettle();
      await tester.tap(find.text(first.title));
      await tester.pumpAndSettle();
      final par = tester.getRect(find.text('Par: ${first.par}'));
      final chapter = tester.getRect(
        find.text(sundaySettings['masonry']!.name.toUpperCase()),
      );
      expect(par.left, greaterThan(chapter.right));
      final stars = find.descendant(
        of: find.byTooltip('Show star requirements'),
        matching: find.byType(Icon),
      );
      expect(tester.getCenter(stars.at(1)).dx, closeTo(par.center.dx, 1));
      expect(tester.getTopLeft(stars.first).dy, greaterThan(par.bottom));
      expect(
        par.bottom,
        lessThanOrEqualTo(tester.getTopLeft(find.text(first.title)).dy),
      );
      final lesson = catalog.firstWhere((c) => c.id == 'masonry').guide;
      expect(
        find.descendant(
          of: find.byType(TutorialBubble),
          matching: find.text(lesson),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Tap to launch'));
      await tester.pump();
      expect(find.byType(TutorialBubble), findsNothing);
      final position = tester
          .widget<GameBoard>(find.byType(GameBoard))
          .route
          .first
          .position;
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zen'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text(first.zenTitle), findsOneWidget);
      await tester.tap(find.text('Resume'));
      await tester.pump();
      final board = tester.widget<GameBoard>(find.byType(GameBoard));
      expect(board.route.first.level.id, first.id);
      expect(board.route.first.position, position);
      expect(find.text(first.zenGoal), findsOneWidget);
      expect(find.textContaining('1/20'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
