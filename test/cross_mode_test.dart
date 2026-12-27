import 'dart:convert';
import 'dart:io';

import 'package:beam_blips/art.dart';
import 'package:beam_blips/board.dart';
import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/main.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/audit.dart' as audit;
import 'support/book_navigation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'each active obstacle appears once per five boards on winning routes',
    () async {
      Future<String> load(String path) => File(path).readAsString();
      const order = ['gate', 'sweeperLane', 'beam'];
      final lessons = <String>{};
      for (final (book, chapters) in [
        ('timed', await loadTimedBook(load)),
        ('insane', await loadInsaneBook(load)),
      ]) {
        final routes = jsonDecode(
          await load('test/fixtures/${book}_routes.json'),
        );
        final seen = <String>{};
        for (final (i, chapter) in chapters.indexed) {
          final expected = order.take(i + 1).toList();
          for (var slot = 0; slot < 20; slot += 5) {
            final found = <String>[];
            for (final level in chapter.levels.skip(slot).take(5)) {
              final pieces = [
                for (final _ in level.gates.keys) 'gate',
                for (final _ in level.sweepers) 'sweeperLane',
                for (final _ in level.studio.beams) 'beam',
              ];
              if (pieces.isEmpty) continue;
              final piece = pieces.single;
              found.add(piece);
              if (seen.add(piece)) {
                expect(lessons.add(level.tutorialId!), isTrue);
                expect(level.tutorial, isNotEmpty);
                expect(level.zenTutorial, isNotEmpty);
                expect(level.zenTutorial, isNot(level.tutorial));
              }
              final f = routes[level.id];
              final route = audit.replay(
                level,
                (f['taps'] as List).cast<int>(),
                f['beat'],
              );
              expect(route['events'], contains(piece), reason: level.id);
            }
            expect(
              found,
              unorderedEquals(expected),
              reason: '${chapter.id} at $slot',
            );
          }
        }
      }
    },
  );

  Level pair(Json pieces) => Level({
    'id': 'pair',
    'insane': true,
    'title': 'Pair',
    'goal': '',
    'par': 0,
    'rows': ['>E..', '>..E'],
    ...pieces,
  });

  test(
    'a gate rebounds only the arriving ball and counts against clean docking',
    () {
      final level = pair({
        'gates': [
          {'x': 1, 'y': 1, 'n': 3, 'open': 1, 'ph': 0},
        ],
      });
      var run = Run(level).advance();
      expect(run.balls.first.docked, isTrue);
      expect(run.balls.last.bounced, isTrue);
      expect(run.bounces, 1);
      for (var i = 0; i < 4; i++) {
        run = run.advance();
      }
      expect(run.won, isTrue);
      expect(run.starsAt(Duration.zero), 11);
    },
  );

  test(
    'the second ball can hit a moving sweeper between beats or a live beam',
    () {
      final lane = {
        'a': [0, 1],
        'b': [1, 1],
      };
      final sweep = Run(
        pair({
          'sweep': [
            {...lane, 'ph': 1},
          ],
        }),
      ).advance();
      expect(sweep.collision, Collision.sweeper);
      expect(sweep.contact!.fraction, .5);
      final beam = Run(
        pair({
          'beams': [
            {...lane, 'period': 4, 'phase': 3},
          ],
        }),
      ).advance();
      expect(beam.collision, Collision.beam);
      expect(beam.contact!.point, const Cell(1, 1));
      expect(beam.won, isFalse);
    },
  );

  late List<Chapter> classic, time, challenge;
  setUpAll(() async {
    classic = await loadCatalog(rootBundle.loadString);
    time = await loadTimedBook(rootBundle.loadString);
    challenge = await loadInsaneBook(rootBundle.loadString);
  });

  for (final style in PlayStyle.values) {
    for (final name in ['Time', 'Challenge']) {
      testWidgets('${style.label} $name lessons wait for a launch tap', (
        tester,
      ) async {
        final chapters = name == 'Time' ? time : challenge;
        final levels = chapters.expand((c) => c.levels).toList();
        final lesson = levels.firstWhere((l) => l.sweepers.isNotEmpty);
        SharedPreferences.setMockInitialValues({
          'playStyle': style.name,
          'played.flip-1': true,
          '${style.name}.continue.${levels.first.id}': lesson.id,
          for (final l in levels.takeWhile((l) => l != lesson))
            '${style.name}.stars.${l.id}': 7,
        });
        final prefs = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          GameApp(
            chapters: classic,
            timedChapters: time,
            insaneChapters: challenge,
            settings: prefs,
          ),
        );
        await tester.pumpAndSettle();
        await openSuggestedLevel(tester, book: name);
        final board = find.byType(GameBoard);
        GameBoard current() => tester.widget<GameBoard>(board);
        expect(current().route.first.level.id, lesson.id);
        expect(current().waitingToLaunch, isTrue);
        final message = find.text(
          style == PlayStyle.zen ? lesson.zenTutorial! : lesson.tutorial!,
        );
        expect(message, findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        expect(current().route.first.beat, 0);
        await tester.tap(message);
        await tester.pump();
        expect(current().waitingToLaunch, isFalse);
        expect(current().route.first.taps, 0);
        expect(
          prefs.getBool('tutorial.${style.name}.${lesson.tutorialId}'),
          isTrue,
        );
        await tester.tap(find.byTooltip('Home'));
        await tester.pumpAndSettle();
        await openSuggestedLevel(
          tester,
          book: name,
          autoLaunch: name == 'Time',
        );
        expect(current().waitingToLaunch, name == 'Challenge');
        expect(find.text(lesson.tutorial!), findsNothing);
        expect(find.text(lesson.zenTutorial!), findsNothing);
        await tester.tap(find.byTooltip('Home'));
        await tester.pumpAndSettle();
      });
    }
  }
}
