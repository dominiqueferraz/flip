import 'dart:io';

import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/companion_panel.dart';
import 'package:beam_blips/main.dart';
import 'package:beam_blips/tutorial_bubble.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/book_navigation.dart';

void main() {
  Future<String> load(String path) async => File(path).readAsStringSync();
  for (final style in PlayStyle.values) {
    testWidgets('${style.label} taps outside controls play exactly once', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(951, 669);
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'playStyle': style.name});
      await tester.pumpWidget(
        GameApp(
          chapters: await loadCatalog(load),
          settings: await SharedPreferences.getInstance(),
        ),
      );
      await openSuggestedLevel(tester);
      final field = find.byType(GameBoard);
      GameBoard board() => tester.widget<GameBoard>(field);
      final panel = find.byType(CompanionPanel);
      final side = tester.getRect(panel);
      final course = tester.getRect(field);
      final heading = tester.widget<CompanionPanel>(panel);
      final title = tester.getCenter(find.text(heading.title));
      final stars = find.byTooltip('Pause and view stars');
      await tester.tap(stars);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();
      expect(board().waitingToLaunch, isTrue);
      await tester.tapAt(title);
      await tester.pump();
      expect(board().waitingToLaunch, isFalse);
      expect(board().route.first.taps, 0);
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      final tip = find.byKey(const ValueKey('tutorial-paper'));
      expect(tester.getRect(panel), side);
      expect(tester.getRect(field), course);
      await tester.tap(tip);
      await tester.pump();
      expect(tip, findsNothing);
      expect(board().route.first.taps, 1);
      expect(tester.getRect(panel), side);
      expect(tester.getRect(field), course);
      final targets = <String, Offset>{
        'outside margin': const Offset(6, 6),
        'gap': Offset((course.right + side.left) / 2, course.center.dy),
        'board': course.center,
        'illustration': tester.getCenter(
          find.descendant(of: panel, matching: find.byType(Image)),
        ),
        'title': title,
        'objective': tester.getCenter(find.text(heading.goal)),
        'paper beside targets': Offset(
          side.left + 8,
          tester.getCenter(stars).dy,
        ),
        'paper beside buttons': Offset(
          side.left + 8,
          tester.getCenter(find.byTooltip('Home')).dy,
        ),
      };
      for (final target in targets.entries) {
        final before = board().route.first.taps;
        await tester.tapAt(target.value);
        await tester.pump();
        expect(board().route.first.taps, before + 1, reason: target.key);
      }
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resume'));
      await tester.pump();
      expect(board().route.first.taps, targets.length + 1);
      tester.view.physicalSize = const Size(466, 678);
      tester.view.padding = const FakeViewPadding(right: 84, bottom: 34);
      await tester.pump();
      for (final point in [
        const Offset(40, 350),
        tester.getCenter(find.text(heading.title)),
        tester.getCenter(find.text(heading.goal)),
      ]) {
        final before = board().route.first.taps;
        await tester.tapAt(point);
        await tester.pump();
        expect(board().route.first.taps, before + 1, reason: '$point');
      }
    });

    for (final book in ['Classic', 'Time', 'Challenge']) {
      testWidgets('${style.label} $book centres both panes through resizing', (
        tester,
      ) async {
        final view = tester.view;
        addTearDown(view.reset);
        view.devicePixelRatio = 1;
        void resize(Size size, FakeViewPadding padding) {
          view.physicalSize = size;
          view.padding = padding;
          view.viewPadding = padding;
        }

        const cover = Size(466, 678);
        const right = FakeViewPadding(right: 84, bottom: 34);
        const left = FakeViewPadding(left: 84, bottom: 34);
        const pad = FakeViewPadding(top: 32, bottom: 20);
        const inside = Size(951, 669);
        resize(cover, right);
        SharedPreferences.setMockInitialValues({
          'playStyle': style.name,
          'played.flip-1': true,
        });
        await tester.pumpWidget(
          GameApp(
            chapters: await loadCatalog(load),
            timedChapters: await loadTimedBook(load),
            insaneChapters: await loadInsaneBook(load),
            settings: await SharedPreferences.getInstance(),
          ),
        );
        final home = find.byKey(const ValueKey('home-content'));
        for (final (size, insets) in [
          (cover, right),
          (inside, left),
          (const Size(1210, 834), pad),
          (cover, right),
        ]) {
          resize(size, insets);
          await tester.pumpAndSettle();
          expect(tester.getCenter(home), size.center(Offset.zero));
          expect(find.text(book).hitTestable(), findsOneWidget);
        }
        await openSuggestedLevel(
          tester,
          book: book,
          autoLaunch: book == 'Time',
        );
        final board = find.byType(GameBoard);
        final panel = find.byType(CompanionPanel);
        final bubble = find.byKey(const ValueKey('tutorial-paper'));
        final initial = tester.widget<GameBoard>(board).route.first.level;
        final pause = find.byTooltip('Pause');
        final coverBoard = tester.getRect(board);
        final coverPause = tester.getRect(pause);
        expect(tester.getCenter(board).dx, cover.width / 2);
        if (book != 'Time') {
          expect(coverBoard.contains(tester.getCenter(bubble)), isTrue);
        }
        for (final (size, insets) in [
          (inside, right),
          (inside, left),
          (const Size(1210, 834), pad),
          (const Size(960, 600), const FakeViewPadding()),
        ]) {
          resize(size, insets);
          await tester.pump();
          final course = tester.getRect(board);
          final side = tester.getRect(panel);
          expect(course.center.dy, closeTo(size.height / 2, .01));
          expect(side.center.dy, closeTo(course.center.dy, .01));
          expect(side.left, greaterThan(course.right));
          expect(course.left, closeTo(size.width - side.right, .01));
          expect((course.right + side.left) / 2, closeTo(size.width / 2, .01));
          expect(side.left - course.right, greaterThanOrEqualTo(40));
          expect(
            tester.widget<GameBoard>(board).route.first.level,
            same(initial),
          );
          if (book != 'Time') {
            final tip = tester.getRect(bubble);
            expect(tip.left, lessThan(course.right));
            expect(tip.right, greaterThan(side.left));
            expect(tip.overlaps(tester.getRect(pause)), isFalse);
          }
          for (final target in initial.challengesFor(
            ink: style == PlayStyle.pocket,
          )) {
            expect(
              find.descendant(of: panel, matching: find.text(target)),
              findsOneWidget,
            );
          }
          for (final label in [
            'Home',
            'Book',
            'Chapter',
            'Pause',
            if (book == 'Time') 'Double speed',
          ]) {
            expect(find.byTooltip(label).hitTestable(), findsOneWidget);
            expect(
              tester.getSize(find.byTooltip(label)).width,
              greaterThanOrEqualTo(56),
            );
          }
        }
        resize(inside, right);
        await tester.pump();
        if (book != 'Time') {
          final course = tester.getRect(board);
          final side = tester.getRect(panel);
          final button = tester.getRect(pause);
          await tester.tap(bubble);
          await tester.pump();
          expect(tester.widget<GameBoard>(board).waitingToLaunch, isFalse);
          expect(find.byType(TutorialBubble), findsNothing);
          expect(tester.getRect(board), course);
          expect(tester.getRect(panel), side);
          expect(tester.getRect(pause), button);
        }
        await tester.tap(find.byTooltip('Pause and view stars'));
        await tester.pumpAndSettle();
        final card = find.byKey(const ValueKey('pause-card'));
        expect(tester.getCenter(card), inside.center(Offset.zero));
        await tester.tap(find.text('Resume'));
        await tester.pump();
        resize(cover, right);
        await tester.pump();
        expect(panel, findsNothing);
        expect(tester.getRect(board), coverBoard);
        expect(tester.getRect(pause), coverPause);
        expect(
          tester.widget<GameBoard>(board).route.first.level,
          same(initial),
        );
        expect(find.byTooltip('Pause').hitTestable(), findsOneWidget);
      });
    }
  }
}
