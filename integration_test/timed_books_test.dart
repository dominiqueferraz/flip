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
      '${style.label} opens both books and clears the first time trial',
      (tester) async {
        final classic = await loadCatalog(rootBundle.loadString);
        final timed = await loadTimedBook(rootBundle.loadString);
        SharedPreferences.setMockInitialValues({'playStyle': style.name});
        final settings = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          GameApp(chapters: classic, timedChapters: timed, settings: settings),
        );
        await tester.pumpAndSettle();
        expect(find.text('Classic'), findsOneWidget);
        await tester.tap(
          find.text(style == PlayStyle.zen ? 'Time Garden' : 'Press Time'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Play'), findsOneWidget);
        await tester.tap(
          find.text(style == PlayStyle.zen ? 'Sundial' : 'Photo Finish'),
        );
        await tester.pumpAndSettle();
        final level = timed.first.levels.first;
        await tester.tap(
          find.text(style == PlayStyle.zen ? level.zenTitle : level.title),
        );
        await tester.pumpAndSettle();
        final board = find.byType(GameBoard);
        await tester.tap(board);
        await tester.pumpAndSettle(const Duration(milliseconds: 20));
        expect(
          find.text(
            style == PlayStyle.zen
                ? 'Tap to turn the mirror'
                : 'Tap to flip the paddle',
          ),
          findsOneWidget,
        );
        await tester.tap(board);
        await tester.pumpAndSettle(const Duration(milliseconds: 20));
        expect(settings.getInt('stars.${level.id}'), 7);
        expect(find.textContaining('Cleared · '), findsOneWidget);
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<GameBoard>(board).route.first.level.id,
          timed.first.levels[1].id,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
