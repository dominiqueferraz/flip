import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/main.dart';
import 'package:beam_blips/mechanics/freight.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/audit.dart';
import 'support/book_navigation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<Chapter> chapters;
  setUpAll(() async {
    chapters = await loadCatalog(rootBundle.loadString);
  });

  test('crates can use a numbered cell only after collection', () {
    final data = {
      'id': 'freight-loop',
      'title': 'Freight loop',
      'goal': '',
      'rows': ['>②①E', '.CS.'],
      'par': 1,
    };
    final level = Level(data, mechanic: Freight(data));
    final waiting = Run(level).advance();
    const two = Cell(1, 0);
    expect(waiting.mechanic.piece<Freight>()!.floor, isNot(contains(two)));
    var returning = waiting;
    while (returning.beat < 6) {
      returning = returning.advance();
    }
    expect(returning.mechanic.piece<Freight>()!.floor, contains(two));
    expect(waiting.mechanic.piece<Freight>()!.floor, isNot(contains(two)));
  });

  test(
    'waiting pickups survive contact and groups advance only when complete',
    () {
      final level = Level({
        'id': 'loop',
        'title': 'Loop',
        'goal': '',
        'par': 1,
        'rows': ['>②①①E'],
      });
      final start = Run(level);
      var r = start.advance();
      expect(r.numberedTaken, isEmpty);
      r = r.advance();
      expect(r.activeGroup, 1);
      r = r.advance();
      expect(r.activeGroup, 2);
      r = r.advance();
      expect(r.won, isFalse);
      while (r.beat < 8) {
        r = r.advance();
      }
      expect(r.open, isTrue);
      expect(r.activeGroup, isNull);
      expect(r.collected, isEmpty);
      expect(start.numberedTaken, isEmpty);
      expect(start.activeGroup, 1);
    },
  );

  test('every untinted pilot requires returning to the first cell and has a verified par', () {
    final pilots = chapters
        .expand((c) => c.levels)
        .where((l) => const {'flip-7', 'glass-12', 'swivel-3'}.contains(l.id));
    expect(pilots.map((l) => l.id), ['flip-7', 'glass-12', 'swivel-3']);
    for (final l in pilots) {
      final first = Run(l).advance();
      expect(l.numbered[first.position], greaterThan(1));
      expect(first.numberedTaken, isEmpty);
      final audit = Audit(l)..graph(90000);
      expect(audit.limits['graph'], 'exhausted', reason: l.id);
      expect(audit.witnesses['fewest']!['taps'], hasLength(l.par));
    }
  });

  test('colored groups require both the current number and the right tint', () {
    final level = Level({
      'id': 'colored',
      'title': 'Colored',
      'goal': '',
      'par': 1,
      'rows': ['>②①b.E'],
      'numberedTints': ['violet', 'ivory'],
    });
    var run = Run(level).advance().advance();
    expect(run.numberedTaken, isEmpty);
    expect(run.activeGroup, 1);
    while (run.beat < 10) {
      run = run.advance();
    }
    expect(run.activeGroup, 2);
    expect(run.numberedTaken, {const Cell(2, 0)});
    expect(run.open, isFalse);
  });

  test('both original ordered Color boards have a verified minimum and a zero-star route', () {
    final pilots = chapters
        .expand((c) => c.levels)
        .where((l) => const {'color-10', 'color-7'}.contains(l.id));
    expect(pilots.map((l) => l.id), ['color-10', 'color-7']);
    for (final level in pilots) {
      final audit = Audit(level)..graph(90000);
      expect(audit.limits['graph'], 'exhausted');
      expect(audit.witnesses['fewest']!['taps'], hasLength(level.par));
      expect(audit.masks, contains(0));
    }
  });

  test('Classic spaces out numbered routes after each opening lesson', () {
    final ordered = chapters
        .expand((c) => c.levels)
        .where((l) => l.numbered.isNotEmpty);
    expect(ordered.first.tutorialId, 'numbered');
    expect(
      ordered.firstWhere((l) => l.numberedTints.isNotEmpty).tutorialId,
      'numberedTint',
    );
    for (final chapter in chapters) {
      final slots = [
        for (final (i, l) in chapter.levels.indexed)
          if (l.numbered.isNotEmpty) i + 1,
      ];
      expect(slots.length, inInclusiveRange(3, 4), reason: chapter.id);
      expect(slots.first, greaterThan(5), reason: chapter.id);
      for (var i = 1; i < slots.length; i++) {
        expect(
          slots[i] - slots[i - 1],
          greaterThanOrEqualTo(3),
          reason: chapter.id,
        );
      }
    }
  });

  for (final style in PlayStyle.values) {
    testWidgets('${style.label} waits for launch on the numbered lesson', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'playStyle': style.name,
        'continue.flip-1': 'flip-7',
        'campaign.unlocksBeforeReorder': ['flip-7'],
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(GameApp(chapters: chapters, settings: prefs));
      await openSuggestedLevel(tester);
      final board = find.byType(GameBoard);
      final level = tester.widget<GameBoard>(board).route.first.level;
      expect(
        find.text(
          style == PlayStyle.zen ? level.zenTutorial! : level.tutorial!,
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<GameBoard>(board).route.first.beat, 0);
      await tester.tap(board);
      await tester.pump();
      expect(prefs.getBool('tutorial.${style.name}.numbered'), isTrue);
    });
  }
}
