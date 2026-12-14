import 'dart:collection';
import 'dart:io';

import 'package:beam_blips/catalog.dart';
import 'package:beam_blips/levels.dart';
import 'package:beam_blips/mechanics/clockwork.dart';
import 'package:beam_blips/mechanics/furnace.dart';
import 'package:beam_blips/mechanics/switchboard.dart';
import 'package:beam_blips/rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Classic hazards and switches respond on teaching and mixed boards',
    () async {
      final chapters = await loadCatalog((p) => File(p).readAsString());
      for (final level in chapters.expand((c) => c.levels).skip(3)) {
        expect(missingInteractions(level), isEmpty, reason: level.id);
      }
    },
  );
}

// Look for a consequential encounter, including mistakes. The winning paths
// alone cannot prove that a missed window or a wrong turn can actually fail.
Set<String> missingInteractions(Level level) {
  final s = level.studio, m = level.mechanic;
  final missing = <String>{
    if (level.gates.isNotEmpty) ...['gate', 'closed'],
    if (level.sweepers.isNotEmpty) 'sweeper',
    if (level.amber.isNotEmpty) 'revisit',
    if (level.tunnels.isNotEmpty) 'tunnel',
    if (level.tailLength > 0) 'trail',
    if (m.piece<Switchboard>() != null) ...['switch', 'wall'],
    if (m.piece<Furnace>() != null) 'furnace',
    if (m.piece<Clockwork>() != null) ...['slash', 'backslash'],
    if (s.needles.isNotEmpty) 'puncture',
    if (s.beams.isNotEmpty) 'beam',
    if (s.passages.isNotEmpty) 'passage',
    if (s.paper.isNotEmpty) 'gap',
    if (s.shafts.isNotEmpty) 'down',
    if (s.rings.isNotEmpty) 'up',
    if (s.shields.isNotEmpty) 'spent',
    if (s.stamps.isNotEmpty) ...['quiet', 'active'],
  };
  if (missing.isEmpty) return missing;
  final pending = Queue<Run>()..add(Run(level));
  final seen = <Object>{};
  while (pending.isNotEmpty && missing.isNotEmpty && seen.length < 15000) {
    var r = pending.removeFirst();
    while (r.beat < 100 && missing.isNotEmpty) {
      final n = r.advance(), p = n.position, t = r.targetCell;
      if (n.collision != null) {
        missing.remove(n.collision!.name);
        break;
      }
      if (level.gates.containsKey(t)) {
        missing.remove(n.bounced ? 'closed' : 'gate');
      }
      if (r.turnedAmber.contains(p)) missing.remove('revisit');
      if (n.mechanic.piece<Switchboard>()?.switched == true) {
        missing.remove('switch');
      }
      if (m.piece<Switchboard>()?.walls.containsKey(t) == true) {
        missing.remove('wall');
      }
      final angle = m.mirrorAt(p, n.beat);
      if (angle != null) missing.remove(angle ? 'backslash' : 'slash');
      if (!n.bounced) {
        if (level.tunnels.containsKey(t)) missing.remove('tunnel');
        if (s.passages.containsKey(t)) missing.remove('passage');
        if (s.shafts.contains(p)) missing.remove(n.inverted ? 'up' : 'down');
        if (s.needles.contains(p) && r.shielded) missing.remove('spent');
        if (s.stamps.containsKey(p)) {
          missing.remove(s.stamps[p]!.fires(n.beat) ? 'active' : 'quiet');
        }
      }
      if (n.won) break;
      if (level.mirrors.containsKey(p)) {
        // With free flips at every contact we can defer a tap until arrival.
        final state = (
          r.position,
          r.direction,
          r.beat,
          r.violet,
          r.inverted,
          r.shielded,
          r.mechanic,
          r.collected,
          r.broken,
          r.turnedAmber,
          r.charges,
          r.body.join(),
          r.collapsed,
          r.usedShields,
        );
        if (!seen.add(state)) break;
        final alternate = (r..flip()).advance();
        if (alternate.collision == null && !alternate.won) {
          pending.add(alternate);
        }
      }
      r = n;
    }
  }
  return missing;
}
