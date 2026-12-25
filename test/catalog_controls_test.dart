import 'package:beam_blips/achievements.dart';
import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/group_browser.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/book_navigation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<Chapter> classic, time, challenge;
  setUpAll(() async {
    classic = await loadCatalog(rootBundle.loadString);
    time = await loadTimedBook(rootBundle.loadString);
    challenge = await loadInsaneBook(rootBundle.loadString);
  });
  testWidgets('difficulty reorder keeps prior access and discoveries', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'playStyle': 'zen',
      'tutorial.pocket.flip-1': true,
      'stars.needles-1': 5,
      'stars.flip-6': 4,
      'finished.flip-6': true,
      'continue.flip-1': 'needles-2',
      'zen.finished.timed-pond-10': true,
      'zen.continue.timed-stones-1': 'timed-channels-6',
      'zen.stars.timed-crossing-16': 7,
      'zen.stars.insane-1-5': 5,
      'zen.continue.insane-1-1': 'insane-1-8',
    });
    final settings = await SharedPreferences.getInstance();
    Future<void> openApp() async {
      await tester.pumpWidget(
        GameApp(
          chapters: classic,
          timedChapters: time,
          insaneChapters: challenge,
          settings: settings,
        ),
      );
      await tester.pumpAndSettle();
    }

    const savedBoards = {
      'Classic': 'needles-2',
      'Time': 'timed-channels-6',
      'Challenge': 'insane-1-8',
    };
    for (var launch = 0; launch < 2; launch++) {
      await openApp();
      expect(
        settings.getStringList('campaign.unlocksBeforeNumbered'),
        contains('flip-11'),
      );
      expect(settings.getInt('stars.flip-6'), 4);
      for (final entry in savedBoards.entries) {
        final timed = entry.key == 'Time';
        await openSuggestedLevel(tester, book: entry.key, autoLaunch: timed);
        final board = tester.widget<GameBoard>(find.byType(GameBoard));
        expect(board.route.first.level.id, entry.value);
        expect(board.waitingToLaunch, !timed);
        await tester.tap(find.byTooltip('Home'));
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox());
    }

    final ledger = AchievementLedger(settings, [classic, time, challenge]);
    final entries = ledger.collection(PlayStyle.zen);
    expect(
      entries
          .singleWhere((entry) => entry.id == 'chapter.timed-crossing')
          .earned,
      isTrue,
    );

    await settings.setString('playStyle', 'pocket');
    await openApp();
    for (final (book, group, id) in [
      ('Time', time[3], 'timed-channels-6'),
      ('Challenge', challenge[0], 'insane-1-8'),
    ]) {
      await tester.tap(find.text(book));
      await tester.pumpAndSettle();
      final browser = tester.widget<GroupBrowser>(find.byType(GroupBrowser));
      expect(
        browser.isUnlocked(
          browser.chapters.indexOf(group),
          group.levels.indexWhere((level) => level.id == id),
        ),
        isFalse,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
  });

  for (final edition in PlayStyle.values) {
    for (final book in ['Classic', 'Time', 'Challenge']) {
      testWidgets(
        'Every unscored $book level has its controls in ${edition.label}',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(390, 844);
          addTearDown(tester.view.reset);
          final chapters = switch (book) {
            'Time' => time,
            'Challenge' => challenge,
            _ => classic,
          };
          final ids = [
            for (final group in chapters)
              for (final level in group.levels) level.id,
          ];
          SharedPreferences.setMockInitialValues({
            'playStyle': edition.name,
            'played.flip-1': true,
            // Unlock every board while leaving its score at zero.
            'campaign.unlocksBeforeReorder': ids,
          });
          final settings = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            GameApp(
              chapters: classic,
              timedChapters: time,
              insaneChapters: challenge,
              settings: settings,
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(book));
          await tester.pumpAndSettle();
          GroupBrowser browser() =>
              tester.widget<GroupBrowser>(find.byType(GroupBrowser));
          for (final (chapterIndex, chapter) in chapters.indexed) {
            for (final (levelIndex, level) in chapter.levels.indexed) {
              browser().onGroup(chapterIndex);
              await tester.pump();
              browser().onLevel(levelIndex);
              await tester.pump();
              final board = tester.widget<GameBoard>(find.byType(GameBoard));
              expect(board.route.first.level.id, level.id);
              for (final label in [
                'Home',
                'Book',
                'Chapter',
                'Pause',
                'Pause and view stars',
              ]) {
                expect(
                  find.byTooltip(label).hitTestable(),
                  findsOneWidget,
                  reason: '${level.id}: $label during play',
                );
              }
              await tester.tap(find.byTooltip('Pause'));
              await tester.pump();
              for (final label in ['Resume', 'Restart']) {
                expect(
                  find.text(label).hitTestable(),
                  findsOneWidget,
                  reason: '${level.id}: $label during pause',
                );
              }
              for (final label in [
                'Home',
                'Book',
                'Chapter',
                'Reset level stars',
                'Help',
                'Settings',
              ]) {
                expect(
                  find.byTooltip(label).hitTestable(),
                  findsOneWidget,
                  reason: '${level.id}: $label during pause',
                );
              }
              await tester.tap(find.byTooltip('Book'));
              await tester.pump();
              expect(browser().bookName, book);
              expect(browser().selectedGroup, isNull);
            }
          }
        },
      );
    }
  }
}
