import 'package:beam_blips/main.dart' as game;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('play and navigate the bundled catalog on a phone', (
    tester,
  ) async {
    await game.main();
    await tester.pumpAndSettle();
    if (find.text('Choose your play style').evaluate().isNotEmpty) {
      await tester.tap(find.text('Sunday Ink'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sunday Ink'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chapters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('One Tap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tap to launch'));
    await tester.pump();
    await tester.tap(find.text('No taps'));
    await tester.pump();
    expect(find.text('Tap 1'), findsOneWidget);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restart'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chapters'));
    await tester.pumpAndSettle();
    expect(find.text('Long Tail'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Trail'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Trail'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Long Tail'));
    await tester.tap(find.text('Long Tail'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(
        RegExp('Trail, level 4 of 4', caseSensitive: false),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
