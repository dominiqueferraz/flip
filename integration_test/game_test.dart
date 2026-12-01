import 'package:beam_blips/main.dart' as game;
import 'package:beam_blips/board.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/chapter_setting.dart';
import 'package:flutter/services.dart' show MethodChannel, rootBundle;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const icons = MethodChannel('beam_blips/app_icon');
  // iOS presents an out-of-app confirmation when the edition changes its icon.
  // Keep the navigation tests in the game when switching editions.
  setUp(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      icons,
      (_) async => null,
    );
  });
  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(icons, null);
  });
  testWidgets('play and navigate the bundled catalog on a phone', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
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
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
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
    await tester.tap(find.text('Chapters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paused'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('Tap 1'), findsOneWidget);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restart'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
    await tester.tap(find.text('Chapters'));
    await tester.pumpAndSettle();
    expect(find.text('Cast Off'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Trail'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Trail'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Cast Off').hitTestable(),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Cast Off'));
    await tester.pumpAndSettle();
    expect(find.text('Tap to launch'), findsNothing);
    expect(find.text('Cast Off'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Locked')), findsWidgets);
    await tester.tap(find.text('Chapters'));
    await tester.pumpAndSettle();
    expect(find.text('Cast Off'), findsNothing);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'a style change on a new board keeps its position and changes its setting',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'playStyle': 'pocket',
        'stars.trail-20': 1,
      });
      final catalog = await loadCatalog(rootBundle.loadString);
      final first = catalog.firstWhere((c) => c.id == 'masonry').levels.first;
      await game.main();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chapters'));
      await tester.pumpAndSettle();
      final group = find.text(sundaySettings['masonry']!.name);
      await tester.scrollUntilVisible(
        group.hitTestable(),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(group);
      await tester.pumpAndSettle();
      await tester.tap(find.text(first.title));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tap to launch'));
      await tester.pump();
      final position = tester
          .widget<GameBoard>(find.byType(GameBoard))
          .route
          .first
          .position;
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text(first.zenTitle), findsOneWidget);
      await tester.tap(find.text('Resume'));
      await tester.pump();
      final board = tester.widget<GameBoard>(find.byType(GameBoard));
      expect(board.route.first.level.id, first.id);
      expect(board.route.first.position, position);
      expect(find.text(first.zenGoal), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
