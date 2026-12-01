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

Future<List<Chapter>> loadCatalog(
  Future<String> Function(String path) load, {
  bool playtest = false,
}) async {
  final chapters = playtest
      ? <Chapter>[]
      : readChapters(await load('assets/levels.json'));
  for (final entry in _expansions.entries) {
    if (playtest &&
        !const {'masonry', 'freight', 'clockwork'}.contains(entry.key)) {
      continue;
    }
    final data =
        jsonDecode(await load('assets/chapters/${entry.key}.json')) as Json;
    if (playtest) {
      final finale = (data['levels'] as List).last as Json;
      // A test clear must never unlock a level in the full campaign.
      data['levels'] = [
        {...finale, 'id': 'playtest-${finale['id']}'},
      ];
    }
    chapters.add(Chapter(data, mechanic: entry.value));
  }
  return chapters;
}
