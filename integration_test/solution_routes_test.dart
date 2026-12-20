import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/book_navigation.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Rail Switch opens from a pre-reorder save and clears at par', (
    tester,
  ) async {
    final classic = await loadCatalog(rootBundle.loadString);
    const id = 'gravity-14';
    SharedPreferences.setMockInitialValues({
      'playStyle': PlayStyle.pocket.name,
      'continue.flip-1': id,
      'campaign.unlocksBeforeDifficultyAudit': <String>[],
      'stars.gravity-17': 1,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(GameApp(chapters: classic, settings: prefs));
    await openSuggestedLevel(tester);
    final board = find.byType(GameBoard);
    GameBoard current() => tester.widget<GameBoard>(board);
    expect(current().route.first.level.id, id);
    await tester.tap(board);
    final taps = [2, 4, 18, 22].iterator;
    var pending = taps.moveNext();
    for (
      var frame = 0;
      frame < 500 && prefs.getInt('stars.$id') == null;
      frame++
    ) {
      final beat = current().route.first.beat;
      if (pending && beat >= taps.current) {
        await tester.tap(board);
        pending = taps.moveNext();
      }
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(prefs.getInt('stars.$id'), 4);
  });
}
