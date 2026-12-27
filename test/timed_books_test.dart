import 'dart:convert';
import 'dart:io';

import 'support/book_navigation.dart';

import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/group_browser.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/main.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show UniqueKey, ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show OutlinedButton;
import 'package:shared_preferences/shared_preferences.dart';

// Gates, sweepers and beams depend only on the beat. Glass is the only mutable tile.
// For a given beat and state, the lower tap count dominates every continuation.
({int fastest, int goldTaps, bool slowerClear}) raceLimits(
  Level level, {
  bool avoidBlocks = false,
}) {
  expect(level.glass.length, lessThanOrEqualTo(1));
  var frontier = [Run(level)];
  var fastest = 45, goldTaps = 45, slowerClear = false;
  for (var beat = 1; beat <= (avoidBlocks ? 30 : 44); beat++) {
    final next = <(Cell, Cell, bool, bool), Run>{};
    for (final run in frontier) {
      final target = run.targetCell;
      if (avoidBlocks &&
          level.contains(target) &&
          level.rows[target.y][target.x] == '#') {
        continue;
      }
      final straight = run.advance();
      for (final move in [
        straight,
        if (level.mirrors.containsKey(straight.position))
          (run..flip()).advance(),
      ]) {
        if (move.collision != null) continue;
        if (move.won) {
          if (beat < fastest) fastest = beat;
          if (beat > 30) slowerClear = true;
          if (beat <= 30 && move.taps < goldTaps) goldTaps = move.taps;
          continue;
        }
        final key = (
          move.position,
          move.direction,
          move.flipped,
          move.broken.isNotEmpty,
        );
        if (!next.containsKey(key) || next[key]!.taps > move.taps) {
          next[key] = move;
        }
      }
    }
    if (slowerClear) break;
    frontier = next.values.toList();
  }
  return (fastest: fastest, goldTaps: goldTaps, slowerClear: slowerClear);
}

void main() {
  test('glass recurs and more gold routes require block rebounds', () async {
    final groups = await loadTimedBook((path) => File(path).readAsString());
    final glass = <int>[], banks = <int>[];
    for (final group in groups) {
      glass.add(group.levels.where((l) => l.glass.isNotEmpty).length);
      banks.add(
        group.levels
            .where((l) => raceLimits(l, avoidBlocks: true).fastest > 30)
            .length,
      );
    }
    expect(glass, [0, 4, 6, 8, 9, 13]);
    expect(banks, [4, 4, 5, 6, 7, 8]);
  });

  test('every timed board can earn all four stars', () async {
    final groups = await loadTimedBook((path) => File(path).readAsString());
    final routes = jsonDecode(
      await File('test/fixtures/timed_routes.json').readAsString(),
    ) as Json;
    expect(groups.length, 6);
    final layouts = <String>{};
    for (final (chapter, group) in groups.indexed) {
      expect(group.levels.length, 20);
      for (final (slot, level) in group.levels.indexed) {
        final limits = raceLimits(level);
        final minimumFlips =
            [3, 3, 4, 4, 5, 5][chapter] +
            (slot >= 12 ? 1 : 0) +
            (chapter >= 3 && slot >= 18 ? 1 : 0);
        expect(
          limits.goldTaps,
          greaterThanOrEqualTo(minimumFlips),
          reason: level.id,
        );
        expect(limits.fastest, inInclusiveRange(26, 29), reason: level.id);
        expect(limits.slowerClear, isTrue, reason: level.id);
        expect(layouts.add(level.rows.join()), isTrue, reason: level.id);
        final route = routes.remove(level.id) as Json;
        expect(route['beat'], limits.fastest, reason: level.id);
        var run = Run(level);
        for (var beat = 0; beat < route['beat']; beat++) {
          expect(run.won, isFalse, reason: level.id);
          if ((route['taps'] as List).contains(beat)) run.flip();
          run = run.advance();
          expect(run.collision, isNull, reason: level.id);
        }
        expect(run.won, isTrue, reason: level.id);
        expect(
          run.starsAt(Duration(microseconds: (run.beat * 1000000 / 3).ceil())),
          7,
          reason: level.id,
        );
        expect(
          run.starsAt(
            Duration(microseconds: (run.beat * 1000000 / 6).ceil()),
            doublePace: true,
          ),
          timedPaceStar,
          reason: level.id,
        );
        for (final (seconds, mask) in [(10, 7), (12, 3), (15, 1)]) {
          final cutoff = Duration(seconds: seconds);
          expect(run.starsAt(cutoff), mask);
          expect(
            run.starsAt(cutoff + const Duration(microseconds: 1)),
            mask >> 1,
          );
        }
      }
    }
    expect(routes, isEmpty);
  });

  test('the 2× star requires a clear in five seconds or less', () {
    const cutoff = Duration(seconds: 5);
    final level = Level({
      'id': 'short',
      'title': 'Short',
      'goal': 'Reach the exit.',
      'rows': ['>E'],
      'par': 0,
    }, timed: true);
    final run = Run(level).advance();
    expect(run.won, isTrue);
    expect(run.starsAt(cutoff, doublePace: true), timedPaceStar);
    expect(
      run.starsAt(cutoff + const Duration(microseconds: 1), doublePace: true),
      0,
    );
  });

  testWidgets(
    'Time doubles the board pace and advances after fast and late clears',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 680);
      addTearDown(tester.view.reset);
      final classic = await loadCatalog(
        (path) async => File(path).readAsStringSync(),
      );
      final timed = Chapter({
        'id': 'timed-stones',
        'name': 'Sundial',
        'bg': 0,
        'levels': [
          for (final id in ['race', 'next', 'last'])
            {
              'id': id,
              'title': id,
              'goal': id == 'next'
                  ? 'Reach the well.'
                  : 'Break the glass and reach the well.',
              'rows': id == 'next' ? ['>${'.' * 30}E'] : ['>.g..E'],
              'par': 0,
              if (id != 'next')
                'gates': [
                  {'x': 3, 'y': 0, 'n': 4, 'open': 1, 'ph': 1},
                ],
            },
        ],
      }, timed: true);
      SharedPreferences.setMockInitialValues({
        'playStyle': 'zen',
        'played.flip-1': true,
        'pace': 0,
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        GameApp(chapters: classic, timedChapters: [timed], settings: prefs),
      );
      final button = find.byTooltip('Double speed');
      expect(button, findsNothing);
      await openSuggestedLevel(tester, book: 'Time', autoLaunch: true);
      final boardFinder = find.byType(GameBoard);
      expect(tester.getTopRight(button).dx, tester.getTopRight(boardFinder).dx);
      expect(
        tester.getBottomRight(button).dy,
        lessThanOrEqualTo(tester.getTopRight(boardFinder).dy),
      );
      expect(
        tester.getTopRight(find.text('Break the glass and reach the well.')).dx,
        lessThan(tester.getTopLeft(button).dx),
      );
      final emblem = find.byKey(const ValueKey('zen-footer-illustration'));
      expect(tester.getSize(emblem).width, greaterThanOrEqualTo(48));
      final title = tester.getRect(find.text('race'));
      final imageRight = tester.getTopRight(emblem).dx;
      final controlsLeft = tester.getTopLeft(find.byTooltip('Home')).dx;
      final midpoint = (imageRight + controlsLeft) / 2;
      final stars = tester.getRect(find.byTooltip('Pause and view stars'));
      final clock = tester.getRect(find.textContaining(RegExp(r'^\d+\.\ds$')));
      expect(title.left, greaterThan(imageRight));
      expect(title.right, lessThan(controlsLeft));
      expect(title.center.dx, closeTo(midpoint, .01));
      expect(
        tester.getCenter(find.textContaining('1/3')).dx,
        closeTo(midpoint, .01),
      );
      expect((clock.left + stars.right) / 2, closeTo(midpoint, .01));
      GameBoard board() => tester.widget<GameBoard>(boardFinder);
      Future<void> advance(int frames) async {
        for (var i = 0; i < frames; i++) {
          await tester.pump(const Duration(milliseconds: 20));
        }
      }

      await advance(35);
      expect(board().route.first.beat, 2);
      expect(board().route.first.broken, {const Cell(2, 0)});
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(board().route.first.beat, 2);
      expect(board().route.first.taps, 0);
      expect(find.textContaining('Finish in 5s or less'), findsOneWidget);
      await tester.tap(find.text('Start 2×'));
      await tester.pump();
      expect(board().route.first.beat, 0);
      await advance(18);
      expect(board().route.first.beat, 2);
      expect(board().route.first.broken, {const Cell(2, 0)});
      await advance(42);
      expect(board().route.first.beat, 7);
      expect(board().route.first.position, const Cell(3, 0));
      expect(board().route.first.bounces, 1);
      await advance(17);
      await tester.pumpAndSettle(const Duration(milliseconds: 20));
      expect(
        find.bySemanticsLabel('5 seconds or less at 2×, star earned'),
        findsOneWidget,
      );
      expect(prefs.getInt('zen.stars.race'), timedPaceStar);
      expect(prefs.getString('zen.continue.race'), 'next');
      await tester.tap(find.text('Next'));
      await tester.pump();
      await advance(18);
      expect(board().route.first.beat, 2);
      await advance(7);
      await tester.tap(button);
      await tester.pump();
      expect(board().route.first.beat, 0);
      await advance(18);
      expect(board().route.first.beat, 1);
      expect(prefs.getInt('pace'), 0);

      await tester.tap(button);
      await tester.pump();
      await advance(275);
      await tester.pumpAndSettle(const Duration(milliseconds: 20));
      expect(find.textContaining('Cleared · '), findsOneWidget);
      expect(
        find.bySemanticsLabel('5 seconds or less at 2×, star not earned'),
        findsOneWidget,
      );
      expect(prefs.getInt('zen.stars.next'), 0);
      expect(prefs.getBool('zen.finished.next'), isTrue);
      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(board().route.first.level.id, 'last');
    },
  );

  testWidgets(
    'Time opens on the first Classic launch and stays open after restart',
    (tester) async {
      final classic = await loadCatalog(
        (path) async => File(path).readAsStringSync(),
      );
      final timed = await loadTimedBook(
        (path) async => File(path).readAsStringSync(),
      );
      SharedPreferences.setMockInitialValues({'playStyle': 'zen'});
      final prefs = await SharedPreferences.getInstance();
      Future<void> launch() async {
        await tester.pumpWidget(
          GameApp(
            key: UniqueKey(),
            chapters: classic,
            timedChapters: timed,
            settings: prefs,
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> home() async {
        await tester.tap(find.byTooltip('Home'));
        await tester.pumpAndSettle();
      }

      await launch();
      await tester.tap(find.text('Time'));
      await tester.pumpAndSettle();
      expect(find.text('Play Classic 1 first'), findsOneWidget);
      await openSuggestedLevel(tester);
      await home();
      expect(find.text('Play Classic 1 first'), findsOneWidget);
      await openSuggestedLevel(tester);
      await tester.tap(find.byType(GameBoard));
      await tester.pump();
      await home();
      expect(prefs.getInt('stars.flip-1'), isNull);
      expect(find.text('Play Classic 1 first'), findsNothing);
      await launch();
      await openSuggestedLevel(tester, book: 'Time', autoLaunch: true);
      expect(
        tester.widget<GameBoard>(find.byType(GameBoard)).route.first.level.id,
        timed.first.levels.first.id,
      );
    },
  );

  testWidgets('legacy timed progress survives an edition switch and restart', (
    tester,
  ) async {
    final classic = await loadCatalog((p) async => File(p).readAsStringSync());
    final timed = await loadTimedBook((p) async => File(p).readAsStringSync());
    final levels = timed.first.levels;
    // These IDs follow the order in the save being upgraded.
    const first = 'timed-stones-1',
        second = 'timed-stones-2',
        third = 'timed-stones-3';
    SharedPreferences.setMockInitialValues({
      'playStyle': 'zen',
      'timedBook': true,
      'stars.flip-1': 1,
      'continue.$first': second,
      'finished.$first': true, // A shared clear outside the star thresholds.
      'zen.stars.$second': 7,
      'zen.continue.$first': third,
      'pocket.finished.timed-stones-20': true,
    });
    final prefs = await SharedPreferences.getInstance();
    Future<void> launchApp() async {
      await tester.pumpWidget(
        GameApp(
          key: UniqueKey(),
          chapters: classic,
          timedChapters: timed,
          settings: prefs,
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tapText(String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    Future<void> checkBook(PlayStyle style, String savedId) async {
      await tapText('Time');
      expect(find.text('Time'), findsOneWidget);
      final browser = tester.widget<GroupBrowser>(find.byType(GroupBrowser));
      expect(browser.isUnlocked(0, 1), isTrue);
      final oldSecond = levels.indexWhere((level) => level.id == second);
      expect(browser.isUnlocked(0, oldSecond), isTrue);
      expect(browser.stars(levels[oldSecond]), style == PlayStyle.zen ? 7 : 0);
      final oldChapterOpener = timed[1].levels.indexWhere(
        (level) => level.id == 'timed-terrace-1',
      );
      expect(
        browser.isUnlocked(1, oldChapterOpener),
        style == PlayStyle.pocket,
      );
      await openSuggestedLevel(tester, book: null, autoLaunch: true);
      expect(
        tester.widget<GameBoard>(find.byType(GameBoard)).route.first.level.id,
        savedId,
      );
    }

    await launchApp();
    await checkBook(PlayStyle.zen, third);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tapText('Sunday Ink');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await checkBook(PlayStyle.pocket, second);
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    await tapText('Classic');
    await openSuggestedLevel(tester, book: null);
    await launchApp();
    expect(find.text('Classic'), findsOneWidget);
    await tapText('Settings');
    await tapText('Zen');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await checkBook(PlayStyle.zen, third);
    expect(prefs.getString('pocket.continue.$first'), second);
    expect(prefs.getString('continue.$first'), second);
  });

  for (final style in PlayStyle.values) {
    testWidgets('${style.label} Home books have matching dimensions', (
      tester,
    ) async {
      final classic = await loadCatalog(
        (path) async => File(path).readAsStringSync(),
      );
      final timed = await loadTimedBook(
        (path) async => File(path).readAsStringSync(),
      );
      SharedPreferences.setMockInitialValues({'playStyle': style.name});
      final prefs = await SharedPreferences.getInstance();
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final (width, scale) in [(390.0, 1.0), (320.0, 2.0)]) {
        tester.view.physicalSize = Size(width, 844);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpWidget(
          GameApp(chapters: classic, timedChapters: timed, settings: prefs),
        );
        await tester.pumpAndSettle();
        Size card(String name) => tester.getSize(
          find.ancestor(
            of: find.text(name),
            matching: find.byType(OutlinedButton),
          ),
        );
        expect(card('Classic'), card('Time'));
        expect(tester.takeException(), isNull);
      }
    });
    testWidgets('${style.label} timed clock ignores pauses and held inputs', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final classic = await loadCatalog(
        (path) async => File(path).readAsStringSync(),
      );
      final timed = Chapter({
        'id': 'timed-stones',
        'name': 'Photo Finish',
        'zenName': 'Sundial',
        'bg': 0,
        'levels': [
          for (final id in ['race', 'next', 'last'])
            {
              'id': id,
              'title': id,
              'goal': 'Reach the well.',
              'par': 0,
              'rows': ['>...........................E'],
              if (id == 'last')
                'needles': [
                  [2, 0],
                ],
            },
        ],
      }, timed: true);
      SharedPreferences.setMockInitialValues({
        'playStyle': style.name,
        'played.flip-1': true,
        'continue.flip-1': 'flip-1',
        'pace': style == PlayStyle.zen ? 0 : 3,
      });
      final settings = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        GameApp(chapters: classic, timedChapters: [timed], settings: settings),
      );
      const book = 'Time';
      expect(find.text('Continue'), findsNothing);
      expect(find.text('Chapters'), findsNothing);
      await tester.tap(find.text(book));
      await tester.pumpAndSettle();
      expect(find.text('Play'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Continue'), findsNothing);
      await tester.tap(find.text(book));
      await tester.pumpAndSettle();
      await openSuggestedLevel(tester, book: null, autoLaunch: true);
      final board = find.byType(GameBoard);
      expect(tester.widget<GameBoard>(board).waitingToLaunch, isFalse);
      expect(find.text('Tap to launch'), findsNothing);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(tester.widget<GameBoard>(board).route.first.beat, 1);
      final gesture = await tester.startGesture(tester.getCenter(board));
      await tester.pump();
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      await gesture.up();
      expect(tester.widget<GameBoard>(board).route.first.beat, 3);
      expect(tester.widget<GameBoard>(board).route.first.taps, 1);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 20));
      await tester.tap(find.text('Resume'));
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      for (
        var i = 0;
        i < 250 && settings.getInt('${style.name}.stars.race') == null;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      expect(settings.getInt('${style.name}.stars.race'), 7);
      expect(settings.getString('${style.name}.continue.race'), 'next');
      expect(settings.getString('continue.flip-1'), 'flip-1');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(tester.widget<GameBoard>(board).waitingToLaunch, isFalse);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle(const Duration(milliseconds: 40));
      expect(find.textContaining('Cleared · '), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r', star earned$')),
        findsNWidgets(3),
      );
      expect(settings.getInt('${style.name}.stars.race'), 7);
      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(tester.widget<GameBoard>(board).waitingToLaunch, isFalse);
      // An active stall consumes real time even though the simulation clamps dt.
      await tester.pump(const Duration(seconds: 16));
      for (
        var i = 0;
        i < 250 && settings.getInt('${style.name}.stars.next') == null;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(settings.getInt('${style.name}.stars.next'), 0);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.widget<GameBoard>(board).route.first.level.id, 'last');
      expect(tester.widget<GameBoard>(board).waitingToLaunch, isFalse);
      for (var i = 0; i < 18; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(
        tester.widget<GameBoard>(board).route.first.collision,
        Collision.puncture,
      );
      for (var i = 0; i < 28; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      final restarted = tester.widget<GameBoard>(board);
      expect(restarted.waitingToLaunch, isFalse);
      expect(restarted.route.first.collision, isNull);
      expect(restarted.route.first.beat, 1);
      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Classic'));
      await tester.pumpAndSettle();
      expect(find.text('Continue'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await openSuggestedLevel(tester, book: book, autoLaunch: true);
      expect(tester.widget<GameBoard>(board).route.first.level.id, 'last');
      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Classic'));
      await tester.pumpAndSettle();
      await openSuggestedLevel(tester, book: null);
      await tester.pumpAndSettle();
      expect(tester.widget<GameBoard>(board).route.first.level.id, 'flip-1');
      expect(settings.getString('${style.name}.continue.race'), 'last');
      expect(settings.getInt('pace'), style == PlayStyle.zen ? 0 : 3);
    });
  }
}
