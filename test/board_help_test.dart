import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/board_help.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/help_topics.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Tab, TabBar;
import 'package:shared_preferences/shared_preferences.dart';

import 'support/book_navigation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<Chapter> classic, timed, challenge;
  setUpAll(() async {
    classic = await loadCatalog(rootBundle.loadString);
    timed = await loadTimedBook(rootBundle.loadString);
    challenge = await loadInsaneBook(rootBundle.loadString);
  });
  for (final style in PlayStyle.values) {
    for (final book in ['Classic', 'Time', 'Challenge']) {
      testWidgets('${style.label} browses illustrated $book Help and resumes', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({
          'playStyle': style.name,
          'played.flip-1': true,
        });
        final settings = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          GameApp(
            chapters: classic,
            timedChapters: timed,
            insaneChapters: challenge,
            settings: settings,
          ),
        );
        await tester.pumpAndSettle();
        await openSuggestedLevel(
          tester,
          book: book,
          autoLaunch: book == 'Time',
        );
        if (book != 'Time') await tester.tap(find.byType(GameBoard));
        await tester.pump(const Duration(milliseconds: 100));
        final active = tester
            .widget<GameBoard>(find.byType(GameBoard))
            .route
            .first;
        await tester.tap(find.byTooltip('Pause'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Help'));
        await tester.pumpAndSettle();
        if (style == PlayStyle.pocket) {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(320, 660);
          tester.platformDispatcher.textScaleFactorTestValue = 1.5;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpAndSettle();
        }
        final help = tester.widget<BoardHelp>(find.byType(BoardHelp));
        final topics = helpTopics(help.art, help.level, help.chapters);
        for (final tab in topics.map((t) => t.tab).toSet()) {
          final label = find.widgetWithText(Tab, tab);
          await tester.ensureVisible(label);
          await tester.tap(label);
          await tester.pumpAndSettle();
          final bar = tester.widget<TabBar>(find.byType(TabBar));
          expect((bar.tabs[bar.controller!.index] as Tab).text, tab);
          final entries = topics.where((t) => t.tab == tab).toList();
          for (final (i, topic) in entries.indexed) {
            if (i > 0) {
              await tester.tap(find.byTooltip('Next topic'));
              await tester.pumpAndSettle();
            }
            expect(find.text(topic.title).hitTestable(), findsOneWidget);
            final finder = find.ancestor(
              of: find.text(topic.title),
              matching: find.byType(SingleChildScrollView),
            );
            final body = tester.state<ScrollableState>(
              find.descendant(of: finder, matching: find.byType(Scrollable)),
            );
            final overflows = body.position.maxScrollExtent > 1;
            expect(
              find.text('↓ Scroll for more'),
              overflows ? findsOneWidget : findsNothing,
            );
            if (style == PlayStyle.zen) {
              expect(overflows, isFalse, reason: topic.title);
            }
            if (overflows) {
              await tester.drag(
                finder,
                Offset(0, -body.position.maxScrollExtent - 60),
              );
              await tester.pumpAndSettle();
              expect(find.text('↓ Scroll for more'), findsNothing);
            }
            expect(tester.takeException(), isNull, reason: topic.title);
          }
        }
        // Cross a category boundary by swiping and then return with the arrow.
        final firstTab = topics.first.tab;
        final firstLabel = find.widgetWithText(Tab, firstTab);
        await tester.ensureVisible(firstLabel);
        await tester.tap(firstLabel);
        await tester.pumpAndSettle();
        for (
          var i = 1;
          i < topics.where((t) => t.tab == firstTab).length;
          i++
        ) {
          await tester.tap(find.byTooltip('Next topic'));
          await tester.pumpAndSettle();
        }
        await tester.fling(find.byType(PageView), const Offset(-300, 0), 800);
        await tester.pumpAndSettle();
        final bar = tester.widget<TabBar>(find.byType(TabBar));
        expect(bar.controller!.index, 1);
        await tester.tap(find.byTooltip('Previous topic'));
        await tester.pumpAndSettle();
        expect(bar.controller!.index, 0);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(find.text('Paused'), findsOneWidget);
        await tester.ensureVisible(find.text('Resume'));
        await tester.tap(find.text('Resume'));
        await tester.pump();
        expect(
          tester.widget<GameBoard>(find.byType(GameBoard)).route.first,
          same(active),
        );
      });
    }
  }
}
