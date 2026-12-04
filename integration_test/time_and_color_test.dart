import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final style in PlayStyle.values) {
    testWidgets('${style.label} shows tinted pickups and counts taps', (
      tester,
    ) async {
      final catalog = await loadCatalog(rootBundle.loadString);
      for (final id in ['color-13', 'color-19', 'flip-12']) {
        SharedPreferences.setMockInitialValues({
          'playStyle': style.name,
          'continue.flip-1': id,
          'campaign.unlocksBeforeReorder': [id],
        });
        final settings = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          GameApp(key: ValueKey(id), chapters: catalog, settings: settings),
        );
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        final field = find.byType(GameBoard);
        final board = tester.widget<GameBoard>(field).route.first.level;
        expect(board.id, id);
        if (id == 'flip-12') {
          await tester.tap(field);
          await tester.pump(const Duration(milliseconds: 150));
          expect(find.text('No taps'), findsOneWidget);
          await tester.tap(field);
          await tester.pump();
          expect(find.text('Tap 1'), findsOneWidget);
          expect(
            find.textContaining('/ ${board.timeStarSeconds}s'),
            findsNothing,
          );
          await tester.tap(find.byTooltip('Pause'));
          await tester.pumpAndSettle();
          expect(find.text('Resume'), findsOneWidget);
        } else {
          expect(board.bitTints.length, id == 'color-13' ? 3 : 8);
          expect(find.semantics.byLabel(RegExp('Violet pickup')), findsWidgets);
          if (id == 'color-19') {
            expect(
              find.semantics.byLabel(RegExp('Ivory pickup')),
              findsWidgets,
            );
          }
        }
      }
    });
  }
}
