// Feed the JSON lines from tool/audit.dart through stdin, in catalog order.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:beam_blips/levels.dart';

double complexity(Json board) {
  final routes = board['routes'] as Json;
  double effort(Json route) =>
      5 * (route['decisions'] as List).length +
      (route['beat'] as int) / 3 +
      0.55 * (route['turns'] as List).length;
  final chapter = board['chapter'] as String;
  if (chapter.startsWith('timed-')) return effort(routes['gold']);
  if (chapter.startsWith('insane-')) {
    final balls = int.parse(chapter.split('-').last) >= 4 ? 3 : 2;
    return effort(routes['fixture']) + 3 * (balls - 2);
  }
  final easiest = routes.values
      .cast<Json>()
      .map(
        (route) =>
            effort(route) +
            0.6 * min(5, route['bounces'] as int) +
            1.5 * (route['events'] as List).length,
      )
      .reduce(min);
  return easiest + (200 - (board['sampleWins'] as int)) * 0.03;
}

double mean(Iterable<double> scores) =>
    scores.reduce((a, b) => a + b) / scores.length;

Future<void> main() async {
  final groups = <String, List<double>>{};
  final ids = <String>{};
  await for (final line
      in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
    final board = jsonDecode(line) as Json;
    final scores = groups.putIfAbsent(board['chapter'], () => []);
    if (!ids.add(board['id']) || board['slot'] != scores.length + 1) {
      throw FormatException('Duplicate or unordered board ${board["id"]}');
    }
    scores.add(complexity(board));
  }
  if (groups.length != 30) {
    throw StateError('Expected the complete 30-chapter audit');
  }
  final previous = <String, double>{};
  for (final entry in groups.entries) {
    final scores = entry.value;
    if (scores.length != 20) {
      throw StateError('Incomplete chapter ${entry.key}');
    }
    final bands = [
      for (int i = 0; i < 20; i += 5) mean(scores.skip(i).take(5)),
    ];
    stdout.writeln(
      [
        entry.key,
        ...[...bands, mean(scores)].map((v) => v.toStringAsFixed(1)),
      ].join(' | '),
    );
    final book = entry.key.split('-').first;
    final harder = book == 'timed' || book == 'insane';
    if ([1, 2, 3].any((i) => bands[i] <= bands[i - 1]) ||
        harder && mean(scores) <= (previous[book] ?? 0)) {
      stderr.writeln('Review ${entry.key}');
      exitCode = 1;
    }
    previous[book] = mean(scores);
  }
}
