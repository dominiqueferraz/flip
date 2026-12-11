import 'dart:ui' show SemanticsAction;
import 'dart:convert';
import 'dart:io';

import 'package:beam_blips/achievement_badge.dart';
import 'package:beam_blips/achievement_collection.dart';
import 'package:beam_blips/achievements.dart';
import 'package:material_ui/material_ui.dart';
import 'package:beam_blips/art.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/discoveries.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late List<List<Chapter>> books;
  setUpAll(() async {
    Future<String> load(String path) => File(path).readAsString();
    books = [
      await loadCatalog(load),
      await loadTimedBook(load),
      await loadInsaneBook(load),
    ];
  });

  testWidgets(
    'collection aligns titles, shows progress and keeps badges static on a narrow phone',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'achievements.zen.flip-1': 15});
      final ledger = AchievementLedger(
        await SharedPreferences.getInstance(),
        books,
      );
      final position = AchievementBrowserPosition();
      await tester.pumpWidget(
        MaterialApp(
          home: AchievementCollection(
            entries: ledger.collection(PlayStyle.zen),
            scene: const SceneArt(PlayStyle.zen, 'flip'),
            position: position,
          ),
        ),
      );
      expect(find.bySemanticsLabel('Seal Album'), findsOneWidget);
      expect(find.byTooltip('Filter achievements'), findsNothing);
      expect(find.text('10 hidden'), findsOneWidget);
      final badges = find.byType(AchievementBadge);
      expect(badges, findsWidgets);
      expect(
        find.descendant(of: badges, matching: find.byType(Image)),
        findsNothing,
      );
      expect(
        find.descendant(of: badges, matching: find.byType(Icon)),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('rainCheck')), findsNothing);
      final ordered = ledger.collection(PlayStyle.zen)
        ..sort(compareAchievements);
      expect(
        ordered
            .where((e) => e.group == AchievementGroup.stars)
            .map((e) => e.target),
        [10, 60, 180, 360, 1080, 1800],
      );
      expect(
        ordered
            .where((e) => e.group == AchievementGroup.times)
            .map((e) => (e.seconds, e.target)),
        [
          for (final seconds in [10, 12, 15])
            for (final boards in [1, 5, 20]) (seconds, boards),
        ],
      );
      final starTile = find.byKey(const ValueKey('stars.10'));
      final title = find.descendant(
        of: starTile,
        matching: find.text('Earned 10 Stars'),
      );
      final progress = find.descendant(
        of: starTile,
        matching: find.text('3/10'),
      );
      expect(tester.widget<Text>(title).data, 'Earned 10 Stars');
      expect(
        tester.getTopLeft(progress).dy,
        greaterThan(tester.getBottomLeft(title).dy),
      );
      expect(find.text('1 of 82 earned'), findsOneWidget);
      final first = ordered.first;
      expect(find.bySemanticsLabel(first.title), findsOneWidget);
      final target = find.bySemanticsLabel(
        'Cleared a Chapter in Both Editions',
      );
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        tester
            .getSemantics(target)
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isFalse,
      );
      final tiles = ordered
          .where((e) => e.group == AchievementGroup.chapters)
          .take(5)
          .map((e) => tester.getRect(find.byKey(ValueKey(e.id))))
          .toList();
      expect(tiles[0].height, tiles[1].height);
      expect(
        tiles[4].top - tiles[2].top,
        closeTo(tiles[2].top - tiles[0].top, .01),
      );
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      final largeFirst = tester.getRect(find.byKey(ValueKey(first.id)));
      final largeSecond = tester.getRect(find.byKey(ValueKey(ordered[1].id)));
      expect(largeSecond.left, largeFirst.left);
      expect(largeSecond.top, greaterThan(largeFirst.bottom));
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  test('the complete catalog has 82 distinct attainable entries and 600 paired boards', () async {
    SharedPreferences.setMockInitialValues({
      for (final book in books)
        for (final chapter in book)
          for (final level in chapter.levels)
            for (final style in PlayStyle.values)
              'achievements.${style.name}.${level.id}':
                  (1 << (level.starCount + 1)) - 1,
    });
    final ledger = AchievementLedger(
      await SharedPreferences.getInstance(),
      books,
    );
    final entries = ledger.collection(PlayStyle.zen);
    expect(entries.map((e) => e.id).toSet(), hasLength(82));
    expect(
      entries
          .where(
            (e) =>
                e.group != AchievementGroup.creative &&
                e.group != AchievementGroup.mechanics,
          )
          .every((e) => e.earned),
      isTrue,
    );
    expect(entries.singleWhere((e) => e.id == 'editions').count, 600);
    expect(entries.singleWhere((e) => e.id == 'stars.1800').count, 1800);
  });

  test(
    'Challenge adds par and pickup stars without counting legacy clear bits',
    () async {
      final level = books[2].first.levels.first;
      final id = level.id;
      SharedPreferences.setMockInitialValues({
        'achievements.zen.$id': 15, // Three stars and a recorded clear.
        'achievements.reset.pocket.$id': 15,
      });
      final settings = await SharedPreferences.getInstance();
      final ledger = AchievementLedger(settings, books);
      int count(String id) =>
          ledger.collection(PlayStyle.zen).singleWhere((e) => e.id == id).count;
      expect(count('stars.10'), 3);
      expect(count('perfectPair'), 3);
      ledger.recordFinish(DiscoveryRun(null), level, PlayStyle.zen, 15, 0);
      expect(count('stars.10'), 4);
      ledger.recordFinish(DiscoveryRun(null), level, PlayStyle.pocket, 17, 0);
      expect(count('stars.10'), 5);
      expect(count('perfectPair'), 3);
      ledger.recordFinish(DiscoveryRun(null), level, PlayStyle.zen, 17, 0);
      ledger.preserveBeforeStarReset(level, PlayStyle.zen);
      expect(count('perfectPair'), 4);
      expect(count('perfect.2'), 5);
      expect(
        ledger
            .collection(PlayStyle.zen)
            .singleWhere((e) => e.id == 'perfect.2')
            .target,
        553,
      );
    },
  );

  test('reset preserves lifetime stars without attributing a shared clear to an edition', () async {
    final classic = books[0].first.levels.first;
    final timed = books[1].first.levels.first;
    final challenge = books[2].first.levels.first;
    SharedPreferences.setMockInitialValues({
      'stars.${classic.id}': 7,
      'stars.${timed.id}': 7,
      'zen.stars.${challenge.id}': 7,
    });
    final settings = await SharedPreferences.getInstance();
    final ledger = AchievementLedger(settings, books);
    for (final level in [classic, timed, challenge]) {
      ledger.preserveBeforeStarReset(level, PlayStyle.zen);
      final prefix = level == classic ? '' : 'zen.';
      await settings.setInt('${prefix}stars.${level.id}', 0);
      await settings.setBool('${prefix}finished.${level.id}', true);
      ledger.preserveBeforeStarReset(level, PlayStyle.zen);
    }
    // The other edition clears the two boards after the reset.
    for (final level in [timed, challenge]) {
      ledger.recordFinish(DiscoveryRun(null), level, PlayStyle.pocket, 7, 0);
    }
    final entries = {for (final e in ledger.collection(PlayStyle.zen)) e.id: e};
    expect(entries['stars.10']!.count, 9);
    expect(entries['editions']!.count, 1);
    expect(entries['chapter.${books[0].first.id}']!.earned, isTrue);
  });

  test('a 2× star counts as a clear and leaves the time tiers open', () async {
    final level = books[1].first.levels.first;
    SharedPreferences.setMockInitialValues({
      'zen.stars.${level.id}': timedPaceStar,
    });
    final settings = await SharedPreferences.getInstance();
    final ledger = AchievementLedger(settings, books);
    Map<String, Achievement> view() => {
      for (final entry in ledger.collection(PlayStyle.zen)) entry.id: entry,
    };
    final fast = view();
    expect(fast['all']!.count, 1);
    expect(fast['stars.10']!.count, 1);
    expect(fast['time.15.1']!.count, 0);
    expect(fast['time.12.1']!.count, 0);
    expect(fast['time.10.1']!.count, 0);
    ledger.preserveBeforeStarReset(level, PlayStyle.zen);
    await settings.setInt('zen.stars.${level.id}', 0);
    expect(view()['stars.10']!.count, 1);
    ledger.recordFinish(DiscoveryRun(null), level, PlayStyle.zen, 7, 0);
    expect(view()['stars.10']!.count, 4);
  });

  test(
    'old shared progress counts once, editions need independent evidence',
    () async {
      final classic = books[0][0].levels.first,
          timed = books[1][0].levels.first;
      SharedPreferences.setMockInitialValues({
        'stars.${classic.id}': 7,
        'stars.${timed.id}': 7,
        'finished.${books[1][0].levels[1].id}': true,
        'pocket.stars.${books[2][0].levels.first.id}': 5,
        'zen.stars.${books[2][0].levels.first.id}': 3,
      });
      final ledger = AchievementLedger(
        await SharedPreferences.getInstance(),
        books,
      );
      Map<String, Achievement> view() => {
        for (final a in ledger.collection(PlayStyle.zen)) a.id: a,
      };
      final a = view();
      expect(a, hasLength(82));
      expect(a['stars.10']!.count, 9);
      expect(a['editions']!.count, 1);
      expect(a['all']!.count, 4);
      for (final s in [10, 12, 15]) {
        expect(a['time.$s.1']!.earned, isTrue);
      }
      for (final style in PlayStyle.values) {
        ledger.recordFinish(DiscoveryRun(null), classic, style, 3, 0);
        ledger.recordFinish(DiscoveryRun(null), timed, style, 0, 0);
      }
      final b = view();
      expect(b['editions']!.count, 3);
      expect(b['stars.10']!.count, 9);
      expect(b['perfectPair']!.count, 2);
      expect(b['all']!.count, 4);
    },
  );

  test(
    'all discoveries can be earned by playing actual catalog routes',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final ledger = AchievementLedger(prefs, books);
      final routes = <String, dynamic>{};
      for (final file in Directory(
        'test/fixtures',
      ).listSync().whereType<File>()) {
        if (file.path.endsWith('_routes.json')) {
          routes.addAll(jsonDecode(file.readAsStringSync()) as Json);
        }
      }
      for (final book in books) {
        for (final c in book) {
          expect(boardDiscovery(c, c.levels.first), isNull);
          for (final level in c.levels) {
            final kind = boardDiscovery(c, level);
            if (kind == null || ledger.uses(kind) == kind.target) continue;
            final data = routes[level.id];
            for (final path in data is List ? data : [data]) {
              final attempt = DiscoveryRun(kind);
              var r = Run(level);
              for (var i = 0; i < path['beat']; i++) {
                if ((path['taps'] as List).contains(i)) r.flip();
                final next = r.advance();
                attempt.step(r, next);
                if (attempt.immediate) ledger.recordUse(kind, level.id);
                r = next;
              }
              expect(r.won, isTrue, reason: level.id);
              ledger.recordFinish(
                attempt,
                level,
                PlayStyle.zen,
                r.starsAt(Duration.zero),
                attempt.finishEvidence(r),
              );
            }
          }
        }
      }
      expect([
        for (final k in Discovery.values)
          if (ledger.uses(k) != k.target) k.name,
      ], isEmpty);
      final reloaded = AchievementLedger(
        await SharedPreferences.getInstance(),
        books,
      );
      expect(
        reloaded
            .collection(PlayStyle.pocket)
            .where((a) => a.group == AchievementGroup.creative && a.earned),
        hasLength(10),
      );
    },
  );
}
