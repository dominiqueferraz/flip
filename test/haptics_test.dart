import 'package:beam_blips/board.dart';
import 'package:beam_blips/haptics.dart';
import 'package:beam_blips/main.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'support/book_navigation.dart';

Run board(List<String> rows) => Run(
  Level({
    'id': 'feedback',
    'title': 'Feedback',
    'goal': 'Reach the exit',
    'rows': rows,
    'insane': rows.length > 1,
    'par': 0,
  }),
);

void main() {
  for (final enabled in [true, false]) {
    testWidgets('live haptics with sound muted and haptics $enabled', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'playStyle': 'zen',
        'sound': false,
        'haptics': enabled,
      });
      final chapter = Chapter({
        'id': 'flip',
        'name': 'Flip',
        'bg': 0,
        'levels': [
          {
            'id': 'contact',
            'title': 'Contact',
            'goal': 'Reach the well.',
            'rows': ['>#E'],
            'par': 1,
          },
        ],
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(GameApp(chapters: [chapter], settings: prefs));
      final pulses = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            pulses.add(call.arguments as String);
          }
          return null;
        },
      );
      await openSuggestedLevel(tester);
      await tester.pumpAndSettle();
      expect(pulses, isEmpty);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byType(GameBoard));
        await tester.pump();
      }
      for (var i = 0; i < 9; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(
        pulses,
        enabled
            ? [
                'HapticFeedbackType.lightImpact',
                'HapticFeedbackType.selectionClick',
                'HapticFeedbackType.mediumImpact',
              ]
            : isEmpty,
      );
    });
  }

  test('travel is quiet, then pickup and clear feel different', () {
    final start = board(['>.oE']);
    final travel = start.advance();
    final pickup = travel.advance();
    expect(beatHaptic(start, travel), isNull);
    expect(beatHaptic(travel, pickup), HapticFeedback.selectionClick);
    expect(
      beatHaptic(pickup, pickup.advance()),
      HapticFeedback.successNotification,
    );
  });

  test('collision overrides bounce', () {
    final start = board(['>#E']);
    final bounce = start.advance();
    expect(beatHaptic(start, bounce), HapticFeedback.mediumImpact);
    bounce.collision = Collision.sweeper;
    expect(beatHaptic(start, bounce), HapticFeedback.heavyImpact);
  });

  test('a turn on any ball counts and a simultaneous bounce wins', () {
    final turn = board(['>..E', '>/.E']);
    expect(beatHaptic(turn, turn.advance()), HapticFeedback.lightImpact);
    final both = board(['>#.E', '>/.E']);
    expect(beatHaptic(both, both.advance()), HapticFeedback.mediumImpact);
  });
}
