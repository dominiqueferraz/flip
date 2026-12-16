import 'dart:io';

import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/group_browser.dart';
import 'package:beam_blips/main.dart';
import 'package:beam_blips/tutorial_bubble.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:material_ui/material_ui.dart' show OutlinedButton;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/book_navigation.dart';

void main() {
  for (final style in PlayStyle.values) {
    testWidgets(
      '${style.label} keeps pre-reorder access and its selected board',
      (tester) async {
        final classic = await loadCatalog(
          (p) async => File(p).readAsStringSync(),
        );
        final insane = await loadInsaneBook(
          (p) async => File(p).readAsStringSync(),
        );
        final other = style == PlayStyle.zen ? PlayStyle.pocket : PlayStyle.zen;
        SharedPreferences.setMockInitialValues({
          'playStyle': style.name,
          'stars.flip-1': 1,
          '${style.name}.stars.insane-1-20': 7,
          '${style.name}.stars.insane-2-6': 5,
          '${style.name}.continue.insane-1-1': 'insane-2-7',
          '${other.name}.stars.insane-2-14': 1,
        });
        final prefs = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          GameApp(chapters: classic, insaneChapters: insane, settings: prefs),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Challenge'));
        await tester.pumpAndSettle();
        expect(find.text('Challenge'), findsOneWidget);
        final browser = tester.widget<GroupBrowser>(find.byType(GroupBrowser));
        int slot(int n) =>
            insane[1].levels.indexWhere((l) => l.id == 'insane-2-$n');
        expect(browser.isUnlocked(1, 0), isTrue);
        expect(browser.isUnlocked(1, slot(7)), isTrue);
        expect(browser.isUnlocked(1, slot(15)), isFalse);
        expect(browser.stars(insane[1].levels[slot(6)]), 5);
        await openSuggestedLevel(tester, book: null);
        expect(
          tester.widget<GameBoard>(find.byType(GameBoard)).route.first.level.id,
          'insane-2-7',
        );
      },
    );

    testWidgets(
      '${style.label} remembers its Challenge book position and scores a held clear',
      (tester) async {
        final classic = await loadCatalog(
          (path) async => File(path).readAsStringSync(),
        );
        final timed = await loadTimedBook(
          (path) async => File(path).readAsStringSync(),
        );
        final insane = await loadInsaneBook(
          (path) async => File(path).readAsStringSync(),
        );
        SharedPreferences.setMockInitialValues({
          'playStyle': style.name,
          'timedBook': true,
          'continue.timed-stones-1': 'timed-stones-1',
        });
        final prefs = await SharedPreferences.getInstance();
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final app = GameApp(
          chapters: classic,
          timedChapters: timed,
          insaneChapters: insane,
          settings: prefs,
        );
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();
        final lockHint = find.descendant(
          of: find.widgetWithText(OutlinedButton, 'Challenge'),
          matching: find.text('Play Classic 1 first'),
        );
        expect(lockHint, findsOneWidget);
        await tester.tap(find.text('Challenge'));
        await tester.pumpAndSettle();
        expect(find.byType(GroupBrowser), findsNothing);
        await openSuggestedLevel(tester);
        await tester.tap(find.byTooltip('Home'));
        await tester.pumpAndSettle();
        expect(lockHint, findsOneWidget);
        await openSuggestedLevel(tester);
        await tester.tap(find.byType(GameBoard));
        await tester.pump();
        expect(prefs.getInt('stars.flip-1'), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await prefs.reload();
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();
        expect(lockHint, findsNothing);
        await openSuggestedLevel(tester, book: 'Challenge');
        final board = find.byType(GameBoard);
        GameBoard current() => tester.widget<GameBoard>(board);
        expect(current().route.first.balls.length, 2);
        final first = insane.first.levels.first;
        expect(
          find.text(
            style == PlayStyle.zen ? first.zenTutorial! : first.tutorial!,
          ),
          findsOneWidget,
        );
        expect(find.text('Hold to view artwork'), findsNothing);
        expect(find.text('Tap to launch'), findsNothing);

        await tester.tap(find.byType(TutorialBubble));
        await tester.pump();
        expect(find.byType(TutorialBubble), findsNothing);
        expect(current().waitingToLaunch, isFalse);
        // The opening tap launches. The second press turns both mirrors.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        expect(current().route.first.usedSlowdown, isTrue);
        expect(current().route.first.beat, 1);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
        for (
          var i = 0;
          i < 100 && prefs.getInt('${style.name}.stars.insane-1-1') == null;
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        expect(prefs.getInt('${style.name}.stars.insane-1-1'), 13);
        expect(
          prefs.getString('${style.name}.continue.insane-1-1'),
          'insane-1-2',
        );
        expect(prefs.getString('continue.timed-stones-1'), 'timed-stones-1');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        await tester.tap(board);
        await tester.pump();
        await tester.tap(board);
        for (
          var i = 0;
          i < 120 && prefs.getInt('${style.name}.stars.insane-1-1') != 15;
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        expect(prefs.getInt('${style.name}.stars.insane-1-1'), 15);
        await tester.pumpAndSettle();

        // The assisted replay keeps the no-slowdown star on the result card.
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        await tester.tap(board);
        await tester.pump();
        final hold = await tester.startGesture(tester.getCenter(board));
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        await hold.up();
        await tester.pumpAndSettle(const Duration(milliseconds: 40));
        expect(
          find.bySemanticsLabel('No slowdown, star earned'),
          findsOneWidget,
        );
        expect(prefs.getInt('${style.name}.stars.insane-1-1'), 15);
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        await tester.tap(board);
        await tester.pump();
        for (final beat in [6, 11]) {
          for (var i = 0; i < 100 && current().route.first.beat < beat; i++) {
            await tester.pump(const Duration(milliseconds: 40));
          }
          expect(current().route.first.beat, beat);
          await tester.tap(board);
        }
        await tester.pumpAndSettle(const Duration(milliseconds: 40));
        expect(prefs.getInt('${style.name}.stars.insane-1-1'), 31);
        expect(
          find.bySemanticsLabel('Bonus pickup, star earned'),
          findsOneWidget,
        );
        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Classic'));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await openSuggestedLevel(tester, book: 'Challenge');
        final otherStyle = style == PlayStyle.zen
            ? PlayStyle.pocket
            : PlayStyle.zen;
        expect(prefs.getInt('${otherStyle.name}.stars.insane-1-1'), isNull);
        expect(current().route.first.level.id, 'insane-1-2');
        expect(find.byType(TutorialBubble), findsNothing);
      },
    );
  }
}
