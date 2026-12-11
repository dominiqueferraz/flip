import 'package:beam_blips/achievement_badge.dart';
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
    testWidgets('${style.label} reveals a late chapter and level on opening', (
      tester,
    ) async {
      final classic = await loadCatalog(rootBundle.loadString);
      final timed = await loadTimedBook(rootBundle.loadString);
      final chapter = classic.last;
      final target = chapter.levels[17];
      SharedPreferences.setMockInitialValues({
        'playStyle': style.name,
        'continue.flip-1': target.id,
        'stars.${chapter.levels[16].id}': 7,
      });
      await tester.pumpWidget(
        GameApp(
          chapters: classic,
          timedChapters: timed,
          settings: await SharedPreferences.getInstance(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Play'), findsNothing);
      expect(find.text('Continue'), findsNothing);
      await tester.tap(find.text('Classic'));
      await tester.pumpAndSettle();
      final scene = SceneArt(style, chapter.id);
      final chapterTitle = scene.chapterName(
        scene.parade ? chapter.name : chapter.zenName ?? chapter.name,
      );
      final entry = find.text(chapterTitle).hitTestable();
      expect(entry, findsOneWidget);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      final level = find
          .text(scene.parade ? target.title : target.zenTitle)
          .hitTestable();
      expect(level, findsOneWidget);
      await tester.tap(level);
      await tester.pumpAndSettle();
      expect(
        tester.widget<GameBoard>(find.byType(GameBoard)).route.first.level.id,
        target.id,
      );
    });
    testWidgets(
      '${style.label} opens both books and clears the first time trial at both speeds',
      (tester) async {
        final classic = await loadCatalog(rootBundle.loadString);
        final timed = await loadTimedBook(rootBundle.loadString);
        SharedPreferences.setMockInitialValues({
          'playStyle': style.name,
          'played.flip-1': true,
          'pace': 3,
        });
        final settings = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          GameApp(
            chapters: classic,
            timedChapters: timed,
            insaneChapters: await loadInsaneBook(rootBundle.loadString),
            settings: settings,
          ),
        );
        await tester.pumpAndSettle();
        final settingsButton = find.text('Settings');
        final achievements = find.text('Achievements');
        expect(achievements, findsNothing);
        await tester.ensureVisible(settingsButton);
        await tester.tap(settingsButton);
        await tester.pumpAndSettle();
        await tester.tap(achievements);
        await tester.pumpAndSettle();
        expect(find.text('0 of 82 earned'), findsOneWidget);
        expect(find.byTooltip('Filter achievements'), findsNothing);
        expect(find.text('10 hidden'), findsOneWidget);
        expect(find.text('Reclaimed a Spare Shield'), findsNothing);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.text('Classic'), findsOneWidget);
        await tester.tap(find.text('Time'));
        await tester.pumpAndSettle();
        expect(find.text('Play'), findsNothing);
        await tester.tap(
          find.text(style == PlayStyle.zen ? 'Sundial' : 'Photo Finish'),
        );
        await tester.pumpAndSettle();
        final level = timed.first.levels.first;
        await tester.tap(
          find.text(style == PlayStyle.zen ? level.zenTitle : level.title),
        );
        await tester.pump();
        expect(find.text('Hold to view artwork'), findsNothing);
        expect(find.text('Tap to launch'), findsNothing);
        final board = find.byType(GameBoard);
        expect(tester.widget<GameBoard>(board).waitingToLaunch, isFalse);
        final cleared = find.textContaining('Cleared · ');
        Future<void> clearFirst() async {
          // Steer by the live board beat so simulator frame timing can vary.
          final flips = [6, 10, 12, 16].iterator;
          var pending = flips.moveNext();
          for (
            var frame = 0;
            frame < 550 && cleared.evaluate().isEmpty;
            frame++
          ) {
            final beat = tester.widget<GameBoard>(board).route.first.beat;
            if (pending && beat >= flips.current) {
              await tester.tap(board);
              pending = flips.moveNext();
            }
            await tester.pump(const Duration(milliseconds: 30));
          }
          expect(cleared, findsOneWidget);
        }

        await clearFirst();
        expect(settings.getInt('${style.name}.stars.${level.id}'), 7);
        final title = tester.widget<Text>(cleared);
        expect(title.data, matches(r'^Cleared · (?:[89]\.\d|10\.0)s$'));
        expect(title.maxLines, 1);
        expect(title.softWrap, isFalse);
        final discovery = find.text(
          style == PlayStyle.zen
              ? 'Discovered Sundial'
              : 'Discovered Photo Finish',
        );
        expect(discovery, findsOneWidget);
        expect(
          tester.getCenter(find.byType(AchievementBadge)).dy,
          closeTo(tester.getCenter(discovery).dy, .01),
        );
        expect(find.text('Achievement earned'), findsOneWidget);
        expect(
          tester.getTopLeft(discovery).dy,
          greaterThan(tester.getBottomLeft(find.text('10s or less')).dy),
        );
        expect(
          tester.getBottomLeft(discovery).dy,
          lessThan(tester.getTopLeft(find.text('Next')).dy),
        );
        await tester.tap(discovery);
        await tester.pumpAndSettle();
        expect(find.text('Settings'), findsOneWidget);
        expect(find.byTooltip('Filter achievements'), findsNothing);
        expect(discovery.hitTestable(), findsOneWidget);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Retry'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.byTooltip('Double speed'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Finish in 5s or less'), findsOneWidget);
        await tester.tap(find.text('Start 2×'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        if (style == PlayStyle.zen) {
          final illustration = find.byKey(
            const ValueKey('zen-footer-illustration'),
          );
          final imageRight = tester.getTopRight(illustration).dx;
          final controlsLeft = tester.getTopLeft(find.byTooltip('Home')).dx;
          final midpoint = (imageRight + controlsLeft) / 2;
          expect(
            tester.getCenter(find.text(level.zenTitle)).dx,
            closeTo(midpoint, .01),
          );
          expect(
            tester.getCenter(find.textContaining('1/20')).dx,
            closeTo(midpoint, .01),
          );
          final clock = find.textContaining(RegExp(r'^\d+\.\ds$'));
          final stars = find.byTooltip('Pause and view stars');
          expect(
            (tester.getTopLeft(clock).dx + tester.getTopRight(stars).dx) / 2,
            closeTo(midpoint, .01),
          );
        }
        await clearFirst();
        expect(
          tester.widget<Text>(cleared).data,
          matches(r'^Cleared · (?:4\.\d|5\.0)s$'),
        );
        expect(settings.getInt('${style.name}.stars.${level.id}'), 15);
        await tester.pumpAndSettle();
        expect(find.text('5s or less at 2×'), findsOneWidget);
        await tester.tap(find.text('Next'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          tester.widget<GameBoard>(board).route.first.level.id,
          timed.first.levels[1].id,
        );
        await tester.tap(find.byTooltip('Pause'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Achievements'), findsNothing);
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        await tester.tap(achievements);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.text('Resume'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
