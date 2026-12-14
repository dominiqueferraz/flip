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
          ('flip-3', '2 latch passes only'),
          (
            'stamp-1',
            style == PlayStyle.zen
                ? 'Use both print states'
                : 'Use both nozzle states',
          ),
          (
            'fault_lines-1',
            style == PlayStyle.zen ? 'Cross opened kelp' : 'Cross opened seam',
          ),
          ('color-2', '2 violet diamonds'),
          ('color-3', '2 ivory dots'),
          ('color-4', '2 violet diamonds'),
          ('color-13', '3 violet diamonds'),
          ('color-19', 'All 8 pickups'),
          ('needles-7', '1 ivory dot'),
          ('pulse-7', 'No bounces'),
          ('paper-19', '2 violet diamonds'),
          ('gravity-16', 'At most 2 bounces'),
          ('shield-7', '1 violet diamond'),
          ('stamp-16', 'At most 1 bounce'),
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
          await tester.tap(find.byTooltip('Pause and view stars'));
          await tester.pumpAndSettle();
          expect(find.text(target), findsOneWidget);
          await tester.tap(find.text('Resume'));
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
          } else if (board.bitTints.isNotEmpty) {
            expect(board.bitTints.keys, unorderedEquals(board.bits));
            if (board.bitTints.containsValue(true)) {
              expect(
                find.semantics.byLabel(RegExp('Violet pickup')),
                findsWidgets,
              );
            }
            if (board.bitTints.containsValue(false)) {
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
