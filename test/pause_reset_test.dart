import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/group_browser.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show AlertDialog;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<Chapter> classic, timed, insane;
  setUpAll(() async {
    classic = await loadCatalog(rootBundle.loadString);
    timed = await loadTimedBook(rootBundle.loadString);
    insane = await loadInsaneBook(rootBundle.loadString);
  });

  for (final style in PlayStyle.values) {
    for (final book in ['Classic', 'Time', 'Challenge']) {
      testWidgets(
        '${style.label} $book can restart with or without clearing stars',
        (tester) async {
          final chapter = switch (book) {
            'Classic' => classic.first,
            'Time' => timed.first,
            _ => insane.first,
          };
          final level = chapter.levels.first;
          final scene = SceneArt(style, chapter.id);
          final sharedStars = 'stars.${level.id}';
          final savedStars = book == 'Classic'
              ? sharedStars
              : '${style.name}.$sharedStars';
          final otherLevel = 'stars.${chapter.levels[2].id}';
          SharedPreferences.setMockInitialValues({
            'playStyle': style.name,
            'played.flip-1': true,
            sharedStars: 7,
            otherLevel: 5,
            // Exclude migration unlocks to exercise normal completion-based access.
            'campaign.unlocksBeforeReorder': <String>[],
            '${style.name}.timed.unlocksBeforeDifficultyReorder': <String>[],
            '${style.name}.insane.unlocksBeforeReorder': <String>[],
          });
          final settings = await SharedPreferences.getInstance();
          final app = GameApp(
            chapters: classic,
            timedChapters: timed,
            insaneChapters: insane,
            settings: settings,
          );
          final autoLaunch = book == 'Time';
          Future<void> tap(Finder target, {bool startsRun = false}) async {
            await tester.ensureVisible(target);
            await tester.tap(target);
            if (autoLaunch && startsRun) {
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 250));
            } else {
              await tester.pumpAndSettle();
            }
          }

          final pause = find.byTooltip('Pause');
          final reset = find.byTooltip('Reset level stars');
          Finder dialogText(String label) => find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(label),
          );
          final board = find.byType(GameBoard);
          await tester.pumpWidget(app);
          await tester.pumpAndSettle();
          await tap(find.text(book));
          final chapterName = scene.parade
              ? chapter.name
              : chapter.zenName ?? chapter.name;
          await tap(find.text(scene.chapterName(chapterName)));
          final levelTitle = scene.parade ? level.title : level.zenTitle;
          await tap(find.text(levelTitle), startsRun: true);
          await tap(find.byTooltip('Pause and view stars'));
          expect(find.byType(AlertDialog), findsNothing);
          await tap(find.byTooltip('Chapter'));
          GroupBrowser browser() =>
              tester.widget<GroupBrowser>(find.byType(GroupBrowser));
          expect(browser().selectedGroup, 0);
          expect(browser().bookName, book);
          final bookButton = find.text('Book').evaluate().isEmpty
              ? find.byTooltip('Book')
              : find.text('Book');
          await tap(bookButton);
          expect(browser().selectedGroup, isNull);
          expect(browser().bookName, book);
          final paused = find.text('Paused');
          await tap(
            paused.evaluate().isEmpty ? find.byTooltip('Paused') : paused,
          );
          final resumePosition = tester.getCenter(find.text('Resume'));
          final restartPosition = tester.getCenter(find.text('Restart'));
          final resetPosition = tester.getCenter(reset);
          expect(resumePosition.dy, restartPosition.dy);
          expect(restartPosition.dy, resetPosition.dy);
          expect(resumePosition.dx, lessThan(restartPosition.dx));
          expect(restartPosition.dx, lessThan(resetPosition.dx));
          await tap(find.text('Restart'), startsRun: true);
          expect(tester.widget<GameBoard>(board).waitingToLaunch, !autoLaunch);
          expect(settings.getInt(sharedStars), 7);

          if (!autoLaunch) await tester.tap(board);
          await tester.pump();
          await tap(pause);
          await tap(reset);
          final editions = book == 'Classic' ? 'both editions' : style.label;
          expect(dialogText('Reset level stars?'), findsOneWidget);
          expect(
            dialogText(
              'Clear the saved stars for $levelTitle in $editions and restart.',
            ),
            findsOneWidget,
          );
          await tap(dialogText('Cancel'));
          expect(find.text('Paused'), findsOneWidget);
          expect(settings.getInt(sharedStars), 7);
          await tap(reset);
          await tap(dialogText('Clear stars'), startsRun: true);
          expect(tester.widget<GameBoard>(board).waitingToLaunch, !autoLaunch);
          expect(
            tester.widget<GameBoard>(board).route.first.level.id,
            level.id,
          );
          expect(settings.getInt(savedStars), 0);
          if (book != 'Classic') expect(settings.getInt(sharedStars), 7);
          expect(settings.getInt(otherLevel), 5);
          await tap(pause);
          expect(reset.hitTestable(), findsOneWidget);
          await tap(reset);
          expect(dialogText('Restart level?'), findsOneWidget);
          expect(dialogText('$levelTitle has no saved stars.'), findsOneWidget);
          await tap(dialogText('Restart'), startsRun: true);
          expect(tester.widget<GameBoard>(board).waitingToLaunch, !autoLaunch);
          expect(settings.getInt(savedStars), 0);

          await tester.pumpWidget(const SizedBox.shrink());
          await settings.reload();
          await tester.pumpWidget(app);
          await tester.pumpAndSettle();
          await tap(find.text(book));
          expect(browser().stars(level), 0);
          expect(browser().isUnlocked(0, 1), isTrue);
        },
      );
    }
  }
}
