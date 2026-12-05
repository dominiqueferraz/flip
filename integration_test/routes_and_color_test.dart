import '../test/support/book_navigation.dart';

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
    testWidgets(
      '${style.label} shows route targets, tinted pickups and tap counts',
      (tester) async {
        final catalog = await loadCatalog(rootBundle.loadString);
        for (final (id, target) in [
          ('color-13', 'All 3 pickups'),
          ('color-19', 'All 8 pickups'),
          ('flip-12', 'All 7 pickups'),
          ('swivel-10', 'Skip the tunnel'),
          ('trail-1', 'No edge crossings'),
          ('freight-8', 'At most 4 bounces'),
          ('paper-10', 'Bypass the inlet'),
        ]) {
          SharedPreferences.setMockInitialValues({
            'playStyle': style.name,
            'continue.flip-1': id,
            'campaign.unlocksBeforeReorder': [id],
          });
          final settings = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            GameApp(key: ValueKey(id), chapters: catalog, settings: settings),
          );
          await openSuggestedLevel(tester);
          await tester.pumpAndSettle();
          final field = find.byType(GameBoard);
          final board = tester.widget<GameBoard>(field).route.first.level;
          expect(board.id, id);
          await tester.tap(find.byTooltip('Show star requirements'));
          await tester.pumpAndSettle();
          expect(find.text(target), findsOneWidget);
          await tester.tap(find.text('Done'));
          await tester.pumpAndSettle();
          if (id == 'flip-12') {
            await tester.tap(field);
            await tester.pump(const Duration(milliseconds: 150));
            expect(find.text('No taps'), findsOneWidget);
            await tester.tap(field);
            await tester.pump();
            expect(find.text('Tap 1'), findsOneWidget);
            await tester.tap(find.byTooltip('Pause'));
            await tester.pumpAndSettle();
            expect(find.text('Resume'), findsOneWidget);
            expect(find.text(board.challenges[1]), findsOneWidget);
          } else if (id.startsWith('color-')) {
            expect(board.bitTints.length, id == 'color-13' ? 3 : 8);
            expect(
              find.semantics.byLabel(RegExp('Violet pickup')),
              findsWidgets,
            );
            if (id == 'color-19') {
              expect(
                find.semantics.byLabel(RegExp('Ivory pickup')),
                findsWidgets,
              );
            }
          }
        }
      },
    );
  }
}
