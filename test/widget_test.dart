import 'dart:io';

import 'support/book_navigation.dart';

import 'package:beam_blips/main.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/board_viewport.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/play_header.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:beam_blips/art.dart';
import 'package:beam_blips/rules.dart';
import 'package:beam_blips/tutorial_bubble.dart';
import 'package:beam_blips/sunday_ink_paint.dart' show SundayInkStarPainter;
import 'package:beam_blips/levels.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart'
    show Dialog, Icons, OutlinedButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Finder filledChallengeStars() => find.descendant(
  of: find.byType(Dialog),
  matching: find.byWidgetPredicate((widget) {
    if (widget is Icon) return widget.icon == Icons.star_rounded;
    if (widget is! CustomPaint) return false;
    final painter = widget.painter;
    return painter is SundayInkStarPainter && painter.fill > 0;
  }),
);

Iterable<IconData?> scoreIcons(WidgetTester tester, String label) => tester
    .widgetList<Icon>(
      find.descendant(
        of: find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.label == label,
        ),
        matching: find.byType(Icon),
      ),
    )
    .map((icon) => icon.icon);

Finder chapterBrowserAction(String label) {
  final text = find.text(label);
  return text.evaluate().isEmpty ? find.byTooltip(label) : text;
}

Future<void> chooseLevel(
  WidgetTester tester,
  String chapter,
  String level,
) async {
  final classic = find.text('Classic');
  final chapters = classic.evaluate().isNotEmpty
      ? classic
      : find.byTooltip('Book');
  await tester.ensureVisible(chapters);
  await tester.tap(chapters);
  await tester.pumpAndSettle();
  for (final name in [chapter, level]) {
    await tester.scrollUntilVisible(
      find.text(name).hitTestable(),
      160,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets(
    'Landscape artwork preview fills the screen after a canceled drag',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1024, 768);
      addTearDown(tester.view.reset);
      final catalog = await loadCatalog(
        (path) async => File(path).readAsStringSync(),
      );
      SharedPreferences.setMockInitialValues({
        'playStyle': 'zen',
        'continue.flip-1': 'masonry-1',
        'campaign.unlocksBeforeReorder': ['masonry-1'],
      });
      final settings = await SharedPreferences.getInstance();
      await tester.pumpWidget(GameApp(chapters: catalog, settings: settings));
      await openSuggestedLevel(tester);
      await tester.pumpAndSettle();

      final board = find.byType(GameBoard);
      final position = tester.getCenter(board);
      final drag = await tester.startGesture(position);
      await drag.moveBy(const Offset(60, 0));
      await tester.pump(const Duration(seconds: 1));
      await drag.up();
      await tester.pump();
      expect(tester.widget<GameBoard>(board).waitingToLaunch, isTrue);

      final hold = await tester.startGesture(position);
      await tester.pump(const Duration(seconds: 1));
      final image = tester.widget<Image>(find.byType(Image));
      expect(
        (image.image as AssetImage).assetName,
        'assets/art/backdrops/zen-masonry.webp',
      );
      expect(image.fit, BoxFit.cover);
      expect(
        tester.getRect(find.byType(Image)),
        Offset.zero & const Size(1024, 768),
      );
      expect(find.byType(GameBoard), findsNothing);
      await hold.up();
      await tester.pump();
      expect(tester.widget<GameBoard>(board).waitingToLaunch, isTrue);
    },
  );

  testWidgets('Super Fast plays six beats per second after relaunch', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 667);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'playStyle': 'zen'});
    final settings = await SharedPreferences.getInstance();
    final chapters = readChapters(
      File('assets/levels.json').readAsStringSync(),
    );
    final app = GameApp(chapters: chapters, settings: settings);
    await tester.pumpWidget(app);
    await tester.ensureVisible(find.text('Settings'));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Super Fast'));
    await tester.tap(find.text('Super Fast'));
    await tester.pumpAndSettle();
    final last = tester.getRect(find.text('Super Fast'));
    expect(last.right, lessThanOrEqualTo(320));
    for (final label in ['Slow', 'Normal', 'Fast']) {
      final button = tester.getRect(find.text(label));
      expect(button.center.dy, closeTo(last.center.dy, 1));
      expect(button.right, lessThan(last.left));
    }
    expect(settings.getInt('pace'), 3);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app);
    await openSuggestedLevel(tester);
    await tester.tap(find.text('Tap to launch'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final board = tester.widget<GameBoard>(find.byType(GameBoard));
    expect(board.fraction, closeTo(.04 * 6, .001));
  });

  for (final (pace, hold) in [(1, false), (0, false), (1, true)]) {
    testWidgets('route stars at pace $pace with hold $hold', (tester) async {
      final chapter = Chapter({
        'id': 'flip',
        'name': 'Flip',
        'bg': 0,
        'levels': [
          {
            'id': 'route',
            'title': 'Route',
            'goal': 'Reach the well.',
            'rows': ['>....E'],
            'par': hold ? 1 : 0,
          },
        ],
      });
      SharedPreferences.setMockInitialValues({
        'playStyle': 'zen',
        'pace': pace,
      });
      final settings = await SharedPreferences.getInstance();
      await tester.pumpWidget(GameApp(chapters: [chapter], settings: settings));
      await openSuggestedLevel(tester);
      await tester.pumpAndSettle();
      final board = find.byType(GameBoard);
      await tester.pump(const Duration(seconds: 4));
      await tester.tap(board);
      await tester.pump();
      final gesture = hold
          ? await tester.startGesture(tester.getCenter(board))
          : null;
      if (pace == 1 && !hold) {
        await tester.pump(const Duration(milliseconds: 40));
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(const Duration(seconds: 5));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.tap(find.byTooltip('Pause'));
        await tester.pump(const Duration(seconds: 5));
        await tester.tap(find.text('Resume'));
        await tester.pump();
        await tester.tap(find.byTooltip('Pause and view stars'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 5));
        await tester.tap(find.text('Resume'));
        await tester.pump();
      }
      for (var i = 0; i < 180 && settings.getInt('stars.route') == null; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      await gesture?.up();
      expect(settings.getInt('stars.route'), 7);
    });
  }

  for (final style in PlayStyle.values) {
    testWidgets(
      '${style.label} keeps chapter instructions out of every play footer',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.reset);
        final catalog = await loadCatalog(
          (path) async => File(path).readAsStringSync(),
        );
        SharedPreferences.setMockInitialValues({
          'playStyle': style.name,
          'campaign.unlocksBeforeReorder': [
            for (final chapter in catalog)
              for (final level in chapter.levels) level.id,
          ],
        });
        final settings = await SharedPreferences.getInstance();
        Rect? openingBounds;
        List<Rect>? zenFooter;
        for (final chapter in catalog) {
          for (final (i, level) in chapter.levels.indexed) {
            await settings.setString('continue.flip-1', level.id);
            await tester.pumpWidget(
              GameApp(
                key: ValueKey(level.id),
                chapters: catalog,
                settings: settings,
              ),
            );
            await openSuggestedLevel(tester);
            await tester.pump();
            final bounds = tester.getRect(find.byType(GameBoard));
            final artwork = tester.getRect(
              find.descendant(
                of: find.byType(GameBoard),
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is CustomPaint && widget.painter is BoardPainter,
                ),
              ),
            );
            // The heavier frame uses three logical pixels on the inside.
            expect(artwork, bounds.deflate(8), reason: level.id);
            openingBounds ??= bounds;
            expect(bounds, openingBounds, reason: level.id);
            // Zen's opening objective and illustrated footer determine
            // the shared space outside the board for every level.
            final goalHeight = PlayHeader.zenOpeningHeight(
              tester.element(find.byType(PlayHeader)),
              catalog.first.levels.first.zenGoal,
              390,
            );
            expect(bounds.height, 844 - goalHeight - 3 * 48, reason: level.id);
            expect(bounds.width, 390, reason: level.id);
            expect(bounds.bottom, style == PlayStyle.zen ? 700 : 796);
            final ink = style == PlayStyle.pocket;
            expect(
              find.text(ink ? level.goal : level.zenGoal),
              findsOneWidget,
              reason: level.id,
            );
            final guide = ink ? chapter.guide : chapter.zenGuide;
            final lesson =
                (ink ? level.tutorial : level.zenTutorial) ??
                (i == 0 && guide.isNotEmpty ? guide : null);
            final bubble = find.byType(TutorialBubble);
            expect(
              bubble,
              lesson == null ? findsNothing : findsOneWidget,
              reason: level.id,
            );
            if (lesson != null && level.id != 'flip-1') {
              expect(
                find.descendant(of: bubble, matching: find.text(lesson)),
                findsOneWidget,
                reason: level.id,
              );
            }
            if (level.id == 'flip-1') {
              expect(find.text(lesson!), findsNothing);
              final launch = tester.getRect(find.text('Tap to launch'));
              final artwork = tester.getRect(find.text('Hold to view artwork'));
              expect(artwork.top, greaterThan(launch.bottom));
            }
            if (guide.isNotEmpty) {
              expect(
                find.text(guide),
                guide == lesson ? findsOneWidget : findsNothing,
                reason: level.id,
              );
            }
            expect(find.text('No taps'), findsOneWidget, reason: level.id);
            if (!ink) {
              final art = SceneArt(PlayStyle.zen, chapter.id);
              final slots = [
                tester.getRect(find.image(AssetImage(art.zenEmblem))),
                tester.getRect(find.text('No taps')),
                tester.getRect(find.byTooltip('Pause and view stars')),
                for (final label in ['Home', 'Book', 'Chapter', 'Pause'])
                  tester.getRect(find.byTooltip(label)),
                for (final text in [
                  find.text(level.zenTitle),
                  find.textContaining('${i + 1}/${chapter.levels.length}'),
                ])
                  tester.getRect(
                    find
                        .ancestor(of: text, matching: find.byType(SizedBox))
                        .first,
                  ),
              ];
              zenFooter ??= slots;
              expect(slots, zenFooter, reason: level.id);
            }
          }
        }
      },
    );
  }
  for (final style in PlayStyle.values) {
    testWidgets('${style.label} chapter and level names fit at 320 points', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 660);
      addTearDown(tester.view.reset);
      final chapters = await loadCatalog(
        (path) async => File(path).readAsStringSync(),
      );
      SharedPreferences.setMockInitialValues({'playStyle': style.name});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(GameApp(chapters: chapters, settings: prefs));
      await tester.tap(find.text('Classic'));
      await tester.pumpAndSettle();

      void checkTitle(String title, [Finder? entry]) {
        final paragraph = tester.renderObject<RenderParagraph>(
          entry ?? find.text(title),
        );
        final selection = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: title.length),
        );
        expect(
          selection.map((box) => box.top).toSet(),
          hasLength(1),
          reason: title,
        );
        final lastLetter = paragraph
            .getBoxesForSelection(
              TextSelection(
                baseOffset: title.length - 1,
                extentOffset: title.length,
              ),
            )
            .single;
        expect(
          paragraph.localToGlobal(lastLetter.toRect().centerRight).dx,
          lessThanOrEqualTo(320),
          reason: title,
        );
      }

      for (final chapter in chapters) {
        final title = SceneArt(style, chapter.id).chapterName(chapter.name);
        final entry = find.text(title).hitTestable();
        await tester.scrollUntilVisible(
          entry,
          140,
          scrollable: find.byType(Scrollable).last,
        );
        checkTitle(title);
        await tester.tap(entry);
        await tester.pumpAndSettle();
        checkTitle(title);
        for (final level in chapter.levels) {
          final name = style == PlayStyle.zen ? level.zenTitle : level.title;
          final label = find.descendant(
            of: find.byKey(ValueKey(level.id)),
            matching: find.text(name),
          );
          await tester.ensureVisible(label);
          expect(label, findsOneWidget, reason: level.id);
          checkTitle(name, label);
        }
        await tester.tap(chapterBrowserAction('Book'));
        await tester.pumpAndSettle();
      }
    });
  }
  testWidgets('Sunday Ink objectives fit one line on a 320-point phone', (
    tester,
  ) async {
    final chapters = await loadCatalog(
      (path) async => File(path).readAsStringSync(),
    );
    for (final chapter in chapters) {
      for (final (i, level) in chapter.levels.indexed) {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Center(
                child: SizedBox(
                  width: 320,
                  child: PlayHeader(
                    art: SceneArt(PlayStyle.pocket, chapter.id),
                    chapter: SceneArt(
                      PlayStyle.pocket,
                      chapter.id,
                    ).chapterName(chapter.name),
                    number: i + 1,
                    total: chapter.levels.length,
                    par: level.par,
                    title: level.title,
                    goal: level.goal,
                    titleStyle: const TextStyle(fontSize: 27),
                  ),
                ),
              ),
            ),
          ),
        );
        final goal = find.text(level.goal);
        final text = tester.renderObject<RenderParagraph>(goal);
        final boxes = text.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: level.goal.length),
        );
        expect(
          boxes.map((box) => box.top).toSet(),
          hasLength(1),
          reason: level.id,
        );
        final paper = tester.getRect(find.byType(PlayHeader));
        final rect = tester.getRect(goal);
        expect(rect.left, greaterThanOrEqualTo(paper.left), reason: level.id);
        expect(rect.right, lessThanOrEqualTo(paper.right), reason: level.id);
      }
    }
  });
  test(
    'the dock stays at launch and the well opens on the last prerequisite',
    () {
      final level = Level({
        'id': 'dock-well',
        'title': 'Dock and well',
        'goal': 'Reach the well.',
        'rows': ['>1E'],
        'par': 0,
      });
      final ready = Run(level), charged = ready.advance();
      List<CustomPainterSemantics> marks(Run run) => BoardPainter(
        [run],
        0,
        const SceneArt(PlayStyle.zen, 'flip'),
        double.infinity,
        [],
      ).semanticsBuilder(const Size(300, 100));
      final before = marks(ready), after = marks(charged);
      expect(before.first.properties.label, 'Launch dock, points right');
      expect(after.first.rect, before.first.rect);
      expect(before.last.properties.label, 'Exit well, closed');
      expect(after.last.properties.label, 'Exit well, open');
      final glass = Level({
        'id': 'glass',
        'title': 'Pane',
        'goal': 'Break the pane.',
        'rows': ['>g.'],
        'par': 0,
      });
      expect(marks(Run(glass)), hasLength(1));
    },
  );
  for (final style in ['zen', 'pocket']) {
    testWidgets('$style can leave a running level for its book or Home', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(768, 1366);
      addTearDown(tester.view.reset);
      final chapters = readChapters(
        File('assets/levels.json').readAsStringSync(),
      );
      SharedPreferences.setMockInitialValues({'playStyle': style});
      await tester.pumpWidget(
        GameApp(
          chapters: chapters,
          settings: await SharedPreferences.getInstance(),
        ),
      );
      await openSuggestedLevel(tester);
      await tester.pumpAndSettle();
      final board = tester.getRect(find.byType(GameBoard));
      for (final label in ['Home', 'Book', 'Chapter', 'Pause']) {
        expect(find.text(label), findsNothing);
        expect(
          tester.getRect(find.byTooltip(label)).top,
          greaterThanOrEqualTo(board.bottom),
        );
      }
      final home = tester.getRect(find.byTooltip('Home'));
      final book = tester.getRect(find.byTooltip('Book'));
      final chapter = tester.getRect(find.byTooltip('Chapter'));
      final pause = tester.getRect(find.byTooltip('Pause'));
      if (style == 'zen') {
        expect(book.right, closeTo(board.right - 6, .01));
        expect(book.right, pause.right);
        expect(chapter.left, home.left);
        expect(home.right, book.left);
        expect(chapter.right, pause.left);
        expect(home.bottom, chapter.top);
        expect(book.bottom, pause.top);
        final animal = tester.getRect(
          find.image(
            const AssetImage('assets/art/sprites/zen-flip-animal.webp'),
          ),
        );
        expect(animal.height, closeTo(118, .01));
        expect(
          animal.top - home.top,
          closeTo(pause.bottom - animal.bottom, .01),
        );
        final stars = tester.getRect(find.byTooltip('Pause and view stars'));
        final metadata = tester.getRect(find.textContaining('1/20'));
        final name = tester.getRect(find.text('One Tap'));
        final status = tester.getRect(find.text('No taps'));
        expect(metadata.center.dx, closeTo(name.center.dx, .01));
        expect(name.center.dx, closeTo((animal.right + home.left) / 2, .01));
        expect(name.center.dx, closeTo((status.left + stars.right) / 2, .01));
        expect(
          (metadata.top + stars.bottom) / 2,
          closeTo(animal.center.dy, .01),
        );
        final starButton = tester.widget<OutlinedButton>(
          find.descendant(
            of: find.byTooltip('Pause and view stars'),
            matching: find.byType(OutlinedButton),
          ),
        );
        expect(starButton.style?.side?.resolve({}), BorderSide.none);
        expect(metadata.bottom, lessThanOrEqualTo(name.top));
        expect(status.center.dy, closeTo(stars.center.dy, .01));
        expect(stars.height, greaterThanOrEqualTo(48));
        expect(stars.top, greaterThanOrEqualTo(name.bottom));
        final title = tester.widget<Text>(find.text('One Tap'));
        expect(title.data, 'One Tap');
        expect(title.style?.fontFamily, 'Georgia');
        expect(stars.left, greaterThan(animal.right));
        expect(status.right, lessThanOrEqualTo(stars.left));
        expect(stars.right, lessThan(pause.left));
        expect(
          animal.right,
          lessThan(tester.getRect(find.text('One Tap')).left),
        );
      } else {
        expect(home.center.dy, book.center.dy);
        expect(home.center.dy, chapter.center.dy);
        expect(pause.center.dy, home.center.dy);
        expect(book.left, home.right);
        expect(chapter.left, book.right);
        expect(pause.left, chapter.right);
        final stars = tester.getRect(find.byTooltip('Pause and view stars'));
        final label = find.text('Par: 1');
        final par = tester.getRect(label);
        final icons = find.descendant(
          of: find.byTooltip('Pause and view stars'),
          matching: find.byType(Icon),
        );
        expect(tester.getCenter(icons.at(1)).dx, closeTo(par.center.dx, .01));
        expect(tester.getTopLeft(icons.first).dy - par.bottom, closeTo(2, .01));
        expect(stars.height, greaterThanOrEqualTo(48));
        expect(stars.bottom, lessThan(board.top));
        expect(
          tester
              .widget<Text>(label)
              .textSpan!
              .toPlainText(includeSemanticsLabels: false),
          'PAR: 1',
        );
      }
      await tester.tap(find.text('Tap to launch'));
      await tester.pump();
      final field = find.byType(GameBoard);
      final before = tester.widget<GameBoard>(field);
      await tester.tap(find.byTooltip('Pause and view stars'));
      await tester.pumpAndSettle();
      expect(find.text('Paused'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.text('Resume'));
      await tester.pump();
      final after = tester.widget<GameBoard>(field);
      expect(after.route.first.beat, before.route.first.beat);
      expect(after.fraction, before.fraction);
      expect(after.route.first.taps, 0);
      final flipCue = find.text(
        style == 'zen'
            ? 'Tap to turn all mirrors'
            : 'Tap to flip all paddles',
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      expect(flipCue, findsOneWidget);
      GameBoard boardView() => tester.widget(find.byType(GameBoard));
      final pausedBeat = boardView().route.first.beat;
      expect(pausedBeat, 7);
      // Resize the live tutorial from landscape to a compact floating window.
      for (final size in [
        const Size(1194, 834),
        const Size(640, 400),
        const Size(320, 500),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        final board = tester.getRect(find.byType(GameBoard));
        if (size == const Size(1194, 834)) {
          expect(
            tester.getRect(flipCue).left,
            greaterThanOrEqualTo(board.left),
          );
          expect(
            tester.getRect(find.byTooltip('Pause')).left,
            greaterThan(board.right),
          );
        } else if (size.width <= size.height) {
          expect(board.center.dx, closeTo(size.width / 2, .01));
        }
        if (size.width > size.height) {
          expect(board.width, lessThan(size.width));
        }
        final run = boardView().route.first;
        final viewport = BoardViewport(board.size, run.level, run.position);
        if (size.width >= 500) {
          expect(viewport.rowPitch, closeTo(1.0, .01));
        }
        for (final mirror in run.level.mirrors.keys) {
          final center = viewport.screenCenter(mirror);
          expect(center.dy + viewport.cell * .3, lessThan(board.height));
        }
        expect(boardView().route.first.beat, pausedBeat);
        expect(flipCue.hitTestable(), findsOneWidget);
        expect(find.byTooltip('Pause').hitTestable(), findsOneWidget);
      }
      tester.view.physicalSize = const Size(768, 1366);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resume'));
      await tester.pump(const Duration(seconds: 5));
      expect(boardView().route.first.beat, pausedBeat);
      expect(boardView().fraction, 0);
      await tester.tap(flipCue);
      await tester.pump();
      expect(flipCue, findsNothing);
      await tester.tap(find.byTooltip('Book'));
      await tester.pumpAndSettle();
      expect(find.byType(GameBoard), findsNothing);
      await tester.tap(find.text(style == 'pocket' ? 'Mint Swoosh' : 'Flip'));
      await tester.pumpAndSettle();
      await tester.tap(chapterBrowserAction('Book'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Paused'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resume'));
      await tester.pump();
      expect(find.text('Tap 1'), findsOneWidget);
      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Classic'), findsOneWidget);
      // Reopening the game keeps acknowledged tutorials dismissed.
      await tester.pumpWidget(
        GameApp(
          key: const ValueKey('reopened'),
          chapters: chapters,
          settings: await SharedPreferences.getInstance(),
        ),
      );
      await openSuggestedLevel(tester);
      await tester.pumpAndSettle();
      expect(find.byType(TutorialBubble), findsNothing);
      await tester.tap(find.text('Tap to launch'));
      await tester.pump();
      for (var frame = 0; frame < 70; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(boardView().route.first.beat, greaterThan(pausedBeat));
      expect(flipCue, findsNothing);
    });
    for (final id in ['flip-3', 'swivel-1']) {
      testWidgets('$style fits $id and its objective at larger text sizes', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 660);
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final chapters = readChapters(
          File('assets/levels.json').readAsStringSync(),
        );
        final level = chapters
            .expand((c) => c.levels)
            .firstWhere((l) => l.id == id);
        SharedPreferences.setMockInitialValues({
          'playStyle': style,
          'campaign.unlocksBeforeReorder': [level.id],
        });
        await tester.pumpWidget(
          GameApp(
            chapters: chapters,
            settings: await SharedPreferences.getInstance(),
          ),
        );
        final chapter = chapters.firstWhere((c) => c.levels.contains(level));
        final art = SceneArt(PlayStyle.values.byName(style), chapter.id);
        await chooseLevel(tester, art.chapterName(chapter.name), level.title);
        void checkHeading({bool inPlay = false}) {
          final name = tester.getRect(find.text(level.title));
          final goal = find.text(level.goal);
          final bounds = tester.getRect(goal);
          if (!inPlay) {
            expect(bounds.top, closeTo(name.bottom + 3, .01));
            expect(bounds.left, name.left);
            final restart = tester.getRect(find.text('Restart'));
            final strip = [
              'Home',
              'Book',
              'Chapter',
              'Help',
              'Settings',
            ].map((label) => tester.getCenter(find.byTooltip(label))).toList();
            expect(strip.first.dy, greaterThan(restart.bottom));
            expect(strip.map((p) => p.dy).toSet(), hasLength(1));
            expect(strip[0].dx, lessThan(strip[1].dx));
            expect(strip[1].dx, lessThan(strip[2].dx));
            expect(strip[2].dx, lessThan(strip[3].dx));
            expect(strip[3].dx, lessThan(strip[4].dx));
          } else if (style == 'zen') {
            final board = tester.getRect(find.byType(GameBoard));
            expect(bounds.bottom, lessThanOrEqualTo(board.top));
            expect(bounds.left, 8);
            expect(bounds.right, 312);
            expect(name.top, greaterThan(board.bottom));
            expect(tester.widget<Text>(goal).textAlign, TextAlign.center);
          } else {
            expect(name.bottom, lessThan(bounds.top));
            expect(tester.widget<Text>(goal).textAlign, TextAlign.end);
          }
          if (inPlay) {
            expect(
              tester.widget<Text>(find.text(level.title)).softWrap,
              isFalse,
            );
          }
          expect(tester.widget<Text>(goal).style?.fontWeight, FontWeight.w700);
          expect(tester.takeException(), isNull);
        }

        checkHeading(inPlay: true);
        final backdrop = find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName.contains('/backdrops/'),
        );
        final scene = tester.getRect(backdrop);
        final board = tester.getRect(find.byType(GameBoard));
        expect(scene.topLeft, Offset.zero);
        expect(scene.bottomRight, const Offset(320, 660));
        expect(scene.top, lessThan(board.top));
        expect(scene.bottom, greaterThan(board.bottom));
        await tester.tap(find.byTooltip('Pause'));
        await tester.pumpAndSettle();
        checkHeading();
        await tester.ensureVisible(find.text('Resume'));
        await tester.tap(find.text('Resume'));
        await tester.pumpAndSettle();
        final lesson = id == 'flip-3'
            ? 'Fill the latch twice. For the first star, avoid a third pass. From here on, clearing alone unlocks the next board.'
            : 'Amber mirrors flip each time you hit them.';
        final bubble = find.byType(TutorialBubble);
        expect(
          find.descendant(of: bubble, matching: find.text(lesson)),
          findsOneWidget,
        );
        final field = find.byType(GameBoard);
        await tester.pump(const Duration(seconds: 5));
        expect(tester.widget<GameBoard>(field).waitingToLaunch, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(bubble, findsNothing);
        expect(tester.widget<GameBoard>(field).waitingToLaunch, isFalse);
        expect(tester.widget<GameBoard>(field).route.first.taps, 0);
      });
    }
    testWidgets(
      '$style renders the center of a linked mirror and a swivel on contact',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.reset);
        final chapters = [
          Chapter({
            'id': 'swivel',
            'name': 'Swivel',
            'bg': 0,
            'verb': 'Tap to flip.',
            'levels': [
              {
                'id': 'contact',
                'title': 'Contact',
                'goal': 'Reach the exit.',
                'par': 0,
                'rows': [r'>\..', '.q.E', '....'],
              },
            ],
          }),
        ];
        SharedPreferences.setMockInitialValues({'playStyle': style, 'pace': 2});
        await tester.pumpWidget(
          GameApp(
            chapters: chapters,
            settings: await SharedPreferences.getInstance(),
          ),
        );
        await openSuggestedLevel(tester);
        await tester.pumpAndSettle();
        GameBoard board() => tester.widget(find.byType(GameBoard));
        expect(board().waitingToLaunch, isTrue);
        final field = tester.getRect(find.byType(GameBoard));
        final prompt = find.text('Tap to launch');
        final cue = tester.getRect(prompt);
        expect(field.contains(cue.center), isTrue);
        final countY = tester.getCenter(find.text('No taps')).dy;
        expect(countY, greaterThan(field.bottom));
        await tester.tap(prompt);
        await tester.pump();
        expect(prompt, findsNothing);
        expect(tester.getRect(find.byType(GameBoard)), field);
        expect(tester.getCenter(find.text('No taps')).dy, countY);
        expect(board().waitingToLaunch, isFalse);
        await tester.pump(const Duration(milliseconds: 40));
        expect(board().route.first.beat, 0);
        expect(board().fraction, closeTo(.04 * 4.2, .001));
        for (final pivot in [const Cell(1, 0), const Cell(1, 1)]) {
          for (
            var i = 0;
            i < 10 && board().route.first.position != pivot;
            i++
          ) {
            await tester.pump(const Duration(milliseconds: 47));
          }
          final view = board(), arrival = view.route.first;
          expect(arrival.position, pivot);
          expect(arrival.lightAt(view.route[1], view.fraction), pivot);
          expect(view.fraction, 0);
          await tester.pump(const Duration(milliseconds: 47));
          expect(board().fraction, greaterThan(0));
        }
      },
    );
  }
  for (final style in ['zen', 'pocket']) {
    testWidgets('$style reveals only new stars in order', (tester) async {
      final chapter = Chapter({
        'id': 'flip',
        'name': 'Flip',
        'bg': 0,
        'verb': 'Launch.',
        'levels': [
          {
            'id': 'finish',
            'title': 'Finish',
            'goal': 'Reach the well.',
            'rows': ['>E'],
            'par': 0,
          },
        ],
      });
      SharedPreferences.setMockInitialValues({
        'playStyle': style,
        'pace': 2,
        'stars.finish': 1,
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(GameApp(chapters: [chapter], settings: prefs));
      await tester.tap(find.text('Classic'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(style == 'pocket' ? 'Mint Swoosh' : 'Flip'));
      await tester.pumpAndSettle();
      expect(scoreIcons(tester, '1 of 3 stars'), [
        Icons.star_rounded,
        Icons.star_border_rounded,
        Icons.star_border_rounded,
      ]);
      await tester.tap(find.bySemanticsLabel(RegExp('1 of 3 stars')));
      await tester.pumpAndSettle();
      expect(scoreIcons(tester, '1 of 3 stars'), [
        Icons.star_rounded,
        Icons.star_border_rounded,
        Icons.star_border_rounded,
      ]);
      await tester.tap(find.byTooltip('Pause and view stars'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp(r', star earned$')), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r', star not earned$')),
        findsNWidgets(2),
      );
      expect(find.text('No bounces'), findsOneWidget);
      expect(find.text('0 taps or fewer'), findsOneWidget);
      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<GameBoard>(find.byType(GameBoard)).waitingToLaunch,
        isTrue,
      );
      await tester.tap(find.text('Tap to launch'));
      for (var i = 0; i < 40 && find.byType(Dialog).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 32));
      }
      await tester.pump();
      expect(prefs.getInt('stars.finish'), 7);
      final filled = filledChallengeStars();
      expect(filled, findsOneWidget);
      Finder scaleFor(String label) => find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == '$label, star earned',
        ),
        matching: find.byType(Transform),
      );
      await tester.pump(const Duration(milliseconds: 240));
      expect(filled, findsNWidgets(2));
      expect(scaleFor('Finish'), findsNothing);
      if (style == 'pocket') {
        final stars = find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is SundayInkStarPainter,
        );
        expect(stars, findsNWidgets(3));
        final fills = tester
            .widgetList<CustomPaint>(stars)
            .map((w) => (w.painter as SundayInkStarPainter).fill)
            .toList();
        expect(fills, [1, inExclusiveRange(0, 1), 0]);
      }
      await tester.pump(const Duration(milliseconds: 150));
      expect(filled, findsNWidgets(3));
      final horizontalScale = tester
          .widget<Transform>(scaleFor('No bounces'))
          .transform
          .entry(0, 0);
      expect(
        horizontalScale,
        style == 'pocket' ? greaterThan(1.0) : lessThan(1.0),
      );
      await tester.pumpAndSettle();
      expect(filled, findsNWidgets(3));
      expect(scaleFor('No bounces'), findsNothing);
      final actions = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(OutlinedButton),
      );
      expect(actions.hitTestable(), findsNWidgets(5));
      final bounds = List.generate(5, (i) => tester.getRect(actions.at(i)));
      for (final rect in bounds) {
        expect(rect.width, greaterThanOrEqualTo(48));
        expect(rect.height, greaterThanOrEqualTo(48));
      }
      for (var i = 1; i < bounds.length; i++) {
        expect(bounds[i].center.dy, bounds[i - 1].center.dy);
        expect(bounds[i].left - bounds[i - 1].right, closeTo(12, .01));
      }
      expect(
        find.descendant(of: find.byType(Dialog), matching: find.byType(Image)),
        findsNothing,
      );
      final stars = style == 'pocket'
          ? find.byWidgetPredicate(
              (w) => w is CustomPaint && w.painter is SundayInkStarPainter,
            )
          : find.descendant(
              of: find.byType(Dialog),
              matching: find.byIcon(Icons.star_rounded),
            );
      expect(stars, findsNWidgets(3));
      final centers = List.generate(3, (i) => tester.getCenter(stars.at(i)));
      expect(
        centers[1].dx - centers[0].dx,
        closeTo(centers[2].dx - centers[1].dx, .01),
      );
      expect(centers.map((point) => point.dy).toSet(), hasLength(1));
      expect(
        centers[1].dx,
        closeTo(tester.getCenter(find.byType(Dialog)).dx, .01),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text(style == 'zen' ? 'Chapter' : 'Book'),
        ),
      );
      await tester.pumpAndSettle();
      if (style == 'pocket') {
        await tester.tap(find.text('Mint Swoosh'));
        await tester.pumpAndSettle();
      }
      expect(scoreIcons(tester, '3 of 3 stars'), [
        Icons.star_rounded,
        Icons.star_rounded,
        Icons.star_rounded,
      ]);
      await tester.tap(chapterBrowserAction('Home'));
      await tester.pumpAndSettle();
      await openSuggestedLevel(tester);
      await tester.pumpAndSettle();
      expect(find.text('Tap to launch'), findsOneWidget);
    });
  }
  for (final (row, reduced) in [('>E', true), ('>g', false)]) {
    testWidgets(
      'a $row finish with reduced motion $reduced clears immediately',
      (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: reduced);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        final chapter = Chapter({
          'id': 'glass',
          'name': 'Glass',
          'bg': 0,
          'verb': 'Launch.',
          'levels': [
            {
              'id': 'finish',
              'title': 'Finish',
              'goal': 'Finish.',
              'rows': [row],
              'par': 0,
            },
          ],
        });
        SharedPreferences.setMockInitialValues({'playStyle': 'zen', 'pace': 2});
        await tester.pumpWidget(
          GameApp(
            chapters: [chapter],
            settings: await SharedPreferences.getInstance(),
          ),
        );
        await openSuggestedLevel(tester);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tap to launch'));
        GameBoard board() => tester.widget(find.byType(GameBoard));
        for (var i = 0; i < 10 && !board().route.first.won; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        expect(board().route.first.won, isTrue);
        expect(board().exitDrop, 1);
        await tester.pump();
        expect(find.text('Cleared'), findsOneWidget);
        if (reduced) expect(filledChallengeStars(), findsNWidgets(3));
      },
    );
  }
  testWidgets('the Finish star gates play within and across chapters', (
    tester,
  ) async {
    final chapters = readChapters(
      File('assets/levels.json').readAsStringSync(),
    );
    SharedPreferences.setMockInitialValues({
      'playStyle': 'zen',
      'stars.flip-1': 6,
      'stars.flip-20': 1,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(GameApp(chapters: chapters, settings: prefs));
    await chooseLevel(tester, 'Flip', 'Corner');
    expect(find.byType(GameBoard), findsNothing);
    expect(find.text('Corner'), findsOneWidget);
    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Glass'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crosscut'));
    await tester.pumpAndSettle();
    expect(find.byType(GameBoard), findsNothing);
    await tester.tap(find.text('First Crack'));
    await tester.pumpAndSettle();
    expect(find.text('Tap to launch'), findsOneWidget);
  });
  testWidgets('clear the first board, save its stars and advance', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final levels = readChapters(File('assets/levels.json').readAsStringSync());
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(GameApp(chapters: levels, settings: prefs));
    await tester.tap(find.text('Zen'));
    await tester.pumpAndSettle();
    expect(find.text('Play'), findsNothing);
    expect(find.text('Continue'), findsNothing);
    await openSuggestedLevel(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsNothing);
    await openSuggestedLevel(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tap to launch'));
    await tester.pump();
    // Normal speed is three beats per second. Flip during the eighth beat.
    for (var i = 0; i < 48; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.tapAt(tester.getCenter(find.text('No taps')));
    GameBoard board() => tester.widget(find.byType(GameBoard));
    for (var i = 0; i < 75 && !board().route.first.won; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(board().route.first.won, isTrue);
    expect(prefs.getInt('stars.flip-1'), 7);
    expect(board().exitDrop, 0);
    final sizeAtArrival = tester.getSize(find.byType(GameBoard));
    await tester.pump(const Duration(milliseconds: 48));
    expect(board().exitDrop, inExclusiveRange(0, 1));
    expect(tester.getSize(find.byType(GameBoard)), sizeAtArrival);
    for (var i = 0; i < 9; i++) {
      await tester.pump(const Duration(milliseconds: 48));
    }
    expect(board().exitDrop, 1);
    expect(find.text('Cleared'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Corner'), findsOneWidget);
    expect(find.text('Tap to launch'), findsOneWidget);
  });
  for (final (id, successor, beats) in [
    ('color-1', 'color-2', [1, 6, 11]),
    ('flip-3', 'flip-4', [5, 44]),
  ]) {
    testWidgets('a zero-star $id clear unlocks $successor on relaunch', (
      tester,
    ) async {
      final chapters = readChapters(
        File('assets/levels.json').readAsStringSync(),
      );
      SharedPreferences.setMockInitialValues({
        'playStyle': 'zen',
        'continue.flip-1': id,
        'campaign.unlocksBeforeReorder': [id],
        'pace': 3,
      });
      final prefs = await SharedPreferences.getInstance();
      final field = find.byType(GameBoard);
      Future<void> open() async {
        await tester.pumpWidget(
          GameApp(key: UniqueKey(), chapters: chapters, settings: prefs),
        );
        await openSuggestedLevel(tester);
      }

      await open();
      expect(tester.widget<GameBoard>(field).route.first.level.id, id);
      await tester.tap(field);
      final taps = beats.toSet();
      for (var i = 0; i < 300 && prefs.getInt('stars.$id') == null; i++) {
        final run = tester.widget<GameBoard>(field).route.first;
        if (taps.remove(run.beat)) await tester.tap(field);
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(prefs.getInt('stars.$id'), 0);
      expect(prefs.getBool('finished.$id'), isTrue);
      await open();
      expect(tester.widget<GameBoard>(field).route.first.level.id, successor);
    });
  }

  testWidgets(
    'Retry combines challenge stars and Home keeps them after reopening',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 660);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final chapters = readChapters(
        File('assets/levels.json').readAsStringSync(),
      );
      SharedPreferences.setMockInitialValues({
        'playStyle': 'pocket',
        'pace': 2,
        'stars.flip-1': 1,
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(GameApp(chapters: chapters, settings: prefs));
      await chooseLevel(tester, 'Mint Swoosh', 'Corner');
      Future<void> clear(Set<int> taps, int expectedRunStars, int saved) async {
        final prior = prefs.getInt('stars.flip-2') ?? 0;
        await tester.tap(find.text('Tap to launch'));
        final field = find.byType(GameBoard);
        for (
          var i = 0;
          i < 260 && find.byType(Dialog).evaluate().isEmpty;
          i++
        ) {
          final run = tester.widget<GameBoard>(field).route.first;
          if (taps.remove(run.beat)) await tester.tap(field);
          await tester.pump(const Duration(milliseconds: 40));
        }
        final priorCount = [1, 2, 4].where((bit) => (prior & bit) != 0).length;
        expect(filledChallengeStars(), findsNWidgets(priorCount));
        await tester.pumpAndSettle();
        expect(taps, isEmpty);
        expect(
          tester.widget<GameBoard>(field).route.first.starsAt(Duration.zero),
          expectedRunStars,
        );
        expect(find.byType(Dialog), findsOneWidget);
        expect(prefs.getInt('stars.flip-2'), saved);
        expect(filledChallengeStars(), findsNWidgets(saved == 7 ? 3 : 2));
      }

      await clear({9}, 5, 5);
      final dialog = find.byType(Dialog);
      expect(find.text('View achievement progress'), findsNothing);
      tester.platformDispatcher.textScaleFactorTestValue = 1;
      await tester.pumpAndSettle();
      final standardActions = find.descendant(
        of: dialog,
        matching: find.byType(OutlinedButton),
      );
      expect(standardActions.hitTestable(), findsNWidgets(5));
      tester.view.physicalSize = const Size(390, 660);
      await tester.pumpAndSettle();
      expect(standardActions.hitTestable(), findsNWidgets(5));
      for (var i = 1; i < 5; i++) {
        final previous = tester.getRect(standardActions.at(i - 1));
        final current = tester.getRect(standardActions.at(i));
        expect(current.left - previous.right, closeTo(8, .01));
      }
      tester.view.physicalSize = const Size(320, 660);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: dialog, matching: find.text('Corner')),
        findsNothing,
      );
      for (final icon in [
        Icons.home_outlined,
        Icons.arrow_forward_rounded,
        Icons.replay_rounded,
      ]) {
        expect(
          find.descendant(of: dialog, matching: find.byIcon(icon)),
          findsOneWidget,
        );
      }
      await tester.tapAt(const Offset(6, 6));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      final retry = find.widgetWithText(OutlinedButton, 'Retry');
      final home = find.widgetWithText(OutlinedButton, 'Home');
      expect(tester.getCenter(retry).dy, tester.getCenter(home).dy);
      final retryX = tester.getCenter(retry).dx;
      await tester.fling(home, const Offset(-250, 0), 1000);
      await tester.pumpAndSettle();
      expect(tester.getCenter(retry).dx, lessThan(retryX));
      expect(retry.hitTestable(), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      await tester.pumpAndSettle();
      expect(find.text('Corner'), findsOneWidget);
      await clear({2, 12, 15, 18}, 3, 7);
      expect(find.text('Achievement earned'), findsOneWidget);
      expect(
        find.descendant(of: dialog, matching: find.text('Home')).hitTestable(),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(of: dialog, matching: find.text('Home')),
      );
      await tester.pumpAndSettle();
      await openSuggestedLevel(tester);
      await tester.pumpAndSettle();
      expect(find.text('Kickback'), findsOneWidget);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await prefs.reload();
      expect(prefs.getInt('stars.flip-2'), 7);
      await chooseLevel(tester, 'Mint Swoosh', 'Corner');
      await clear({9}, 5, 7);
      await tester.ensureVisible(find.text('Next'));
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Kickback'), findsOneWidget);
    },
  );
  testWidgets('Continue preserves a formerly unlocked board after reordering', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'playStyle': 'zen',
      'continue.flip-1': 'flip-3',
      'stars.flip-1': 7,
      'stars.flip-2': 5,
    });
    final chapters = readChapters(
      File('assets/levels.json').readAsStringSync(),
    );
    final prefs = await SharedPreferences.getInstance();
    for (var launch = 0; launch < 2; launch++) {
      await tester.pumpWidget(GameApp(chapters: chapters, settings: prefs));
      await tester.pumpAndSettle();
      await openSuggestedLevel(tester);
      await tester.pumpAndSettle();
      final board = tester.widget<GameBoard>(find.byType(GameBoard));
      expect(board.route.first.level.id, 'flip-3');
      expect(board.waitingToLaunch, isTrue);
      expect(prefs.getInt('stars.flip-2'), 5);
      await tester.pumpWidget(const SizedBox());
    }
  });
  testWidgets('Continue skips a locked legacy level and keeps chapter stars', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'playStyle': 'zen',
      'lastLevel': 'flip-2',
      'stars.swivel-1': 5,
    });
    final chapters = readChapters(
      File('assets/levels.json').readAsStringSync(),
    );
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(GameApp(chapters: chapters, settings: prefs));
    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    expect(find.text('Second Pass'), findsNothing);
    await tester.scrollUntilVisible(find.text('Swivel'), 180);
    await tester.tap(find.text('Swivel'));
    await tester.pumpAndSettle();
    expect(find.text('Second Pass'), findsOneWidget);
    expect(find.text('Corner'), findsNothing);
    expect(scoreIcons(tester, '2 of 3 stars'), [
      Icons.star_rounded,
      Icons.star_border_rounded,
      Icons.star_rounded,
    ]);
    final unearned = scoreIcons(tester, '0 of 3 stars');
    expect(unearned, isNotEmpty);
    expect(unearned, everyElement(Icons.star_border_rounded));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Second Pass'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await openSuggestedLevel(tester);
    await tester.pumpAndSettle();
    expect(find.text('One Tap'), findsOneWidget);
  });
  testWidgets('launch, flip, restart and choose a level from another chapter', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'stars.trail-19': 1});
    final chapters = readChapters(
      File('assets/levels.json').readAsStringSync(),
    );
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(GameApp(chapters: chapters, settings: prefs));
    await tester.tap(find.text('Sunday Ink'));
    await tester.pumpAndSettle();
    expect(prefs.getString('playStyle'), 'pocket');
    await openSuggestedLevel(tester);
    await tester.pumpAndSettle();
    expect(find.text('One Tap'), findsOneWidget);
    await tester.tap(find.text('Tap to launch'));
    await tester.pump();
    expect(find.text('No taps'), findsOneWidget);
    await tester.tapAt(tester.getCenter(find.text('No taps')));
    await tester.pump();
    expect(find.text('Tap 1'), findsOneWidget);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zen'));
    await tester.pumpAndSettle();
    expect(prefs.getString('playStyle'), 'zen');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('Tap 1'), findsOneWidget);
    await tester.tap(find.byType(GameBoard));
    await tester.pump();
    expect(find.text('Tap 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restart'));
    await tester.pump();
    expect(find.text('Tap to launch'), findsOneWidget);
    expect(find.text('No taps'), findsOneWidget);
    expect(
      tester.widget<GameBoard>(find.byType(GameBoard)).waitingToLaunch,
      isTrue,
    );
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Book'));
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
    expect(
      find.bySemanticsLabel(
        RegExp('Trail, level 19 of 20', caseSensitive: false),
      ),
      findsOneWidget,
    );
    expect(find.text('Take six bits and reach the deep well.'), findsOneWidget);
    await tester.tap(find.byTooltip('Chapter'));
    await tester.pumpAndSettle();
    final opening = find.byKey(const ValueKey('opening-entry'));
    expect(
      find
          .descendant(of: opening, matching: find.text('Cast Off'))
          .hitTestable(),
      findsOneWidget,
    );
    await tester.tap(chapterBrowserAction('Book'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: opening, matching: find.text('Trail')).hitTestable(),
      findsOneWidget,
    );
    await tester.tap(chapterBrowserAction('Paused'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    await openSuggestedLevel(tester);
    await tester.pumpAndSettle();
    expect(
      tester.widget<GameBoard>(find.byType(GameBoard)).route.first.level.id,
      'trail-20',
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(GameApp(chapters: chapters, settings: prefs));
    await tester.pumpAndSettle();
    await openSuggestedLevel(tester);
    await tester.pumpAndSettle();
    expect(
      tester.widget<GameBoard>(find.byType(GameBoard)).route.first.level.id,
      'trail-20',
    );
  });
}
