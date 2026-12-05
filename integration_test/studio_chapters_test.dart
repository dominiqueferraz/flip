import '../test/support/book_navigation.dart';

import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/main.dart';
import 'package:beam_blips/tutorial_bubble.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final edition in PlayStyle.values) {
    testWidgets('${edition.name} opens and teaches every studio chapter', (
      tester,
    ) async {
      final chapters = await loadCatalog(rootBundle.loadString);
      for (var index = 12; index < chapters.length; index++) {
        final chapter = chapters[index], level = chapter.levels.first;
        // A Finish on the preceding finale unlocks the opening lesson.
        SharedPreferences.setMockInitialValues({
          'playStyle': edition.name,
          'stars.${chapters[index - 1].levels.last.id}': 1,
          'continue.flip-1': level.id,
        });
        final settings = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          GameApp(
            key: ValueKey('${edition.name}.${level.id}'),
            chapters: chapters,
            settings: settings,
          ),
        );
        await tester.pumpAndSettle();
        await openSuggestedLevel(tester);
        await tester.pumpAndSettle();
        final board = find.byType(GameBoard);
        expect(tester.widget<GameBoard>(board).route.first.level.id, level.id);
        expect(tester.widget<GameBoard>(board).waitingToLaunch, isTrue);
        expect(find.byType(TutorialBubble), findsOneWidget);
        await tester.tap(board);
        await tester.pump();
        expect(tester.widget<GameBoard>(board).waitingToLaunch, isFalse);
        await tester.tap(find.byTooltip('Pause'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Board guide'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            edition == PlayStyle.zen ? chapter.zenGuide : chapter.guide,
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Restart'));
        await tester.pumpAndSettle();
        expect(tester.widget<GameBoard>(board).route.first.beat, 0);
        expect(find.byType(TutorialBubble), findsNothing);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
