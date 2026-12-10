import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final style in PlayStyle.values) {
    testWidgets(
      '${style.label} launches and docks two and three marked balls',
      (tester) async {
        final classic = await loadCatalog(rootBundle.loadString);
        final timed = await loadTimedBook(rootBundle.loadString);
        final insane = await loadInsaneBook(rootBundle.loadString);
        SharedPreferences.setMockInitialValues({
          'playStyle': style.name,
          'stars.flip-1': 1,
          for (final chapter in insane.take(insane.length - 1))
            '${style.name}.stars.${chapter.levels.last.id}': 1,
        });
        final prefs = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          GameApp(
            chapters: classic,
            timedChapters: timed,
            insaneChapters: insane,
            settings: prefs,
          ),
        );
        await tester.pumpAndSettle();
        for (final (index, chapter) in insane.indexed) {
          final book = find.text('Challenge');
          await tester.ensureVisible(book);
          await tester.tap(book);
          await tester.pumpAndSettle();
          final chapterLabel = find.text(
            style == PlayStyle.zen ? chapter.zenName! : chapter.name,
          );
          await tester.ensureVisible(chapterLabel);
          await tester.tap(chapterLabel);
          await tester.pumpAndSettle();
          final level = chapter.levels.first;
          await tester.tap(
            find.text(style == PlayStyle.zen ? level.zenTitle : level.title),
          );
          await tester.pumpAndSettle();
          final board = find.byType(GameBoard);
          expect(tester.widget<GameBoard>(board).waitingToLaunch, isTrue);
          expect(
            tester.widget<GameBoard>(board).route.first.balls,
            hasLength(index < 3 ? 2 : 3),
          );
          if (index == 0 || index == 3) {
            await tester.tap(board);
            await tester.pump();
            await tester.tap(board);
            await tester.pumpAndSettle(const Duration(milliseconds: 20));
            expect(prefs.getInt('${style.name}.stars.${level.id}'), 15);
            expect(find.text('Cleared'), findsOneWidget);
            await tester.tap(find.text('Home'));
          } else {
            await tester.tap(find.byTooltip('Home'));
          }
          await tester.pumpAndSettle();
        }
      },
    );
  }
}
