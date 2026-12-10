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
import 'package:flutter/widgets.dart' show UniqueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show OutlinedButton;
import 'package:shared_preferences/shared_preferences.dart';

// Timed layouts use linked mirrors, blocks, spikes and at most one glass tile.
// For a given beat and state, the lower tap count dominates every continuation.
({int fastest, int goldTaps, bool slowerClear}) raceLimits(Level level) {
  expect(level.glass.length, lessThanOrEqualTo(1));
  var frontier = [Run(level)];
  var fastest = 45, goldTaps = 45, slowerClear = false;
  for (var beat = 1; beat <= 44; beat++) {
    final next = <(Cell, Cell, bool, bool), Run>{};
    for (final run in frontier) {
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
  test('every timed board has a three-star route at Normal pace', () async {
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
      await openSuggestedLevel(tester, book: 'Time');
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
      await openSuggestedLevel(tester, book: null);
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
            },
        ],
      }, timed: true);
      SharedPreferences.setMockInitialValues({
        'playStyle': style.name,
        'played.flip-1': true,
        'continue.flip-1': 'flip-1',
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
      await openSuggestedLevel(tester, book: null);
      await tester.pumpAndSettle();
      final board = find.byType(GameBoard);
      await tester.tap(board);
      await tester.pump();
      final gesture = await tester.startGesture(tester.getCenter(board));
      await tester.pump();
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      await gesture.up();
      expect(tester.widget<GameBoard>(board).route.first.beat, 3);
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
      await tester.pumpAndSettle();
      await tester.tap(board);
      await tester.pump();
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle(const Duration(milliseconds: 40));
      expect(find.textContaining('Cleared · '), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r', star earned$')),
        findsNWidgets(3),
      );
      expect(settings.getInt('${style.name}.stars.race'), 7);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(board);
      await tester.pump();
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
      await tester.pumpAndSettle();
      expect(tester.widget<GameBoard>(board).route.first.level.id, 'last');
      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Classic'));
      await tester.pumpAndSettle();
      expect(find.text('Continue'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await openSuggestedLevel(tester, book: book);
      await tester.pumpAndSettle();
      expect(tester.widget<GameBoard>(board).route.first.level.id, 'last');
      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Classic'));
      await tester.pumpAndSettle();
      await openSuggestedLevel(tester, book: null);
      await tester.pumpAndSettle();
      expect(tester.widget<GameBoard>(board).route.first.level.id, 'flip-1');
      expect(settings.getString('${style.name}.continue.race'), 'last');
    });
  }
}
