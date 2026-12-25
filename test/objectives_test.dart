import 'dart:io';

import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/levels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('clear objectives keep optional star targets separate', () async {
    Future<String> load(String path) => File(path).readAsString();
    final books = [
      ...await loadCatalog(load),
      ...await loadTimedBook(load),
      ...await loadInsaneBook(load),
    ];
    for (final level in books.expand((chapter) => chapter.levels)) {
      for (final goal in {level.goal, level.zenGoal}) {
        void exclude(String pattern) => expect(
          goal,
          isNot(matches(RegExp(pattern, caseSensitive: false))),
          reason: '${level.id} • ${level.challenges}',
        );

        if (level.timed) {
          exclude(r'\b\d+\s*(s|seconds?)\b');
          expect(goal.contains('glass'), level.glass.isNotEmpty);
        }
        if (!level.needsBits) {
          exclude(
            r'\b(collect|gather|take) (\w+ ){0,3}(pickups?|samples?|diamonds?|dots?|crystals?)\b',
          );
        }
        if (level.bitTints.isNotEmpty) {
          exclude(r'\b(exit|leave|land|return) in (ivory|violet|plum)\b');
        }
        if (level.routeChallenge == RouteChallenge.edgeCrossings &&
            level.routeLimit == 0) {
          exclude(r'\b(wrap|cross the edge)\b');
        }
      }
    }
  });
}
