import 'dart:convert';

import 'chapter_mechanic.dart';
import 'levels.dart';
import 'mechanics/clockwork.dart';
import 'mechanics/fault_lines.dart';
import 'mechanics/freight.dart';
import 'mechanics/furnace.dart';
import 'mechanics/masonry.dart';
import 'mechanics/switchboard.dart';

/// Insertion order determines chapter progression after Trail.
final _expansions = <String, ChapterMechanic Function(Json)>{
  'masonry': Masonry.new,
  'fault_lines': FaultLines.new,
  'switchboard': Switchboard.new,
  'freight': Freight.new,
  'furnace': Furnace.new,
  'clockwork': Clockwork.new,
};

const studioChapters = [
  'needles',
  'pulse',
  'passage',
  'gravity',
  'shield',
  'stamp',
];

ChapterMechanic chapterMechanicForBoard(String chapter, Json board) {
  final guest = board['returning'];
  final guests = guest is String
      ? [guest]
      : (guest as List? ?? const []).cast<String>();
  final ids = [if (_expansions.containsKey(chapter)) chapter, ...guests];
  final pieces = <ChapterMechanic>[];
  for (final id in ids) {
    final factory = _expansions[id];
    if (factory == null || ids.indexOf(id) != ids.lastIndexOf(id)) {
      throw FormatException('Invalid returning mechanic $id on ${board["id"]}');
    }
    pieces.add(factory(board));
  }
  return switch (pieces.length) {
    0 => const ChapterMechanic(),
    1 => pieces.single,
    _ => MixedMechanic(pieces),
  };
}

Future<List<Chapter>> loadTimedBook(
  Future<String> Function(String path) load,
) async => (jsonDecode(await load('assets/chapters/timed.json')) as List)
    .cast<Json>()
    .map((group) => Chapter(group, timed: true))
    .toList();

Future<List<Chapter>> loadInsaneBook(
  Future<String> Function(String path) load,
) async => readChapters(await load('assets/chapters/insane.json'));

Future<List<Chapter>> loadCatalog(
  Future<String> Function(String path) load, {
  bool playtest = false,
}) async {
  final chapters = playtest
      ? <Chapter>[]
      : readChapters(await load('assets/levels.json'));
  for (final id in [..._expansions.keys, ...studioChapters]) {
    if (playtest && !const {'masonry', 'freight', 'clockwork'}.contains(id)) {
      continue;
    }
    final data = jsonDecode(await load('assets/chapters/$id.json')) as Json;
    if (playtest) {
      final finale = (data['levels'] as List).last as Json;
      // A test clear must never unlock a level in the full campaign.
      data['levels'] = [
        {...finale, 'id': 'playtest-${finale['id']}'},
      ];
    }
    chapters.add(
      Chapter(data, mechanic: (board) => chapterMechanicForBoard(id, board)),
    );
  }
  return chapters;
}
