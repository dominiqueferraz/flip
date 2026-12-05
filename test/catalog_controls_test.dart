import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/group_browser.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<Chapter> classic, time, challenge;
  setUpAll(() async {
    classic = await loadCatalog(rootBundle.loadString);
    time = await loadTimedBook(rootBundle.loadString);
    challenge = await loadInsaneBook(rootBundle.loadString);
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
              for (final label in ['Home', 'Book', 'Chapter', 'Pause']) {
                expect(
                  find.byTooltip(label).hitTestable(),
                  findsOneWidget,
                  reason: '${level.id}: $label during play',
                );
              }
              await tester.tap(find.byTooltip('Pause'));
              await tester.pump();
              for (final label in ['Resume', 'Restart', 'Reset']) {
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
