import 'dart:typed_data';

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
import 'package:material_ui/material_ui.dart' show AlertDialog, InkWell;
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

    await tapLabel('Settings');
    for (final edition in ['Zen', 'Sunday Ink']) {
      if (edition == 'Sunday Ink') await tapLabel(edition);
      await tapLabel('About Beam Blips');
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
      expect(find.text('Sound effects'), findsOneWidget);
    }
  });
  testWidgets('launch reaches the native mixer only when sound is enabled', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'playStyle': 'zen'});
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
    await tester.tap(find.text('Play'));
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
    await tester.tap(find.text('Done'));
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
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play'));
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

    await checkStarButton();
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
    await tester.tap(find.text('Chapters'));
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

    checkHeader('Chapters', ['Home']);
    checkTileRow('Flip', 'Glass');
    await tester.tap(find.text('Flip'));
    await tester.pumpAndSettle();
    checkHeader('Flip', ['Chapters', 'Home']);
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
    await tester.tap(find.byTooltip('Chapters'));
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
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restart'));
    await tester.pumpAndSettle();
    await checkStarButton();
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
    await tester.tap(find.text('Chapters'));
    await tester.pumpAndSettle();
    expect(find.text('Cast Off'), findsNothing);
    final heading = find.text('Chapters');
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
    await tester.tap(find.text('Chapters'));
    await tester.pumpAndSettle();
    expect(find.text('Cast Off'), findsNothing);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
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
      await tester.tap(find.text('Chapters'));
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
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text(first.zenTitle), findsOneWidget);
      await tester.tap(find.text('Resume'));
      await tester.pump();
      final board = tester.widget<GameBoard>(find.byType(GameBoard));
      expect(board.route.first.level.id, first.id);
      expect(board.route.first.position, position);
      expect(find.text(first.zenGoal), findsOneWidget);
      expect(find.textContaining('1/20  ·  Par: ${first.par}'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
