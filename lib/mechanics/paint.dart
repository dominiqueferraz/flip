import '../art.dart';
import '../board_paint.dart';
import '../rules.dart';
import '../sunday_ink_paint.dart';
import '../zen_paint.dart';
import 'clockwork.dart';
import 'clockwork_paint.dart';
import 'fault_lines.dart';
import 'fault_lines_paint.dart';
import 'freight.dart';
import 'freight_paint.dart';
import 'furnace.dart';
import 'furnace_paint.dart';
import 'masonry.dart';
import 'masonry_paint.dart';
import 'switchboard.dart';
import 'switchboard_paint.dart';
import 'zen_chapter_paint.dart';

export 'zen_chapter_paint.dart' show chapterLandmarks;

void paintChapterPieces(
  BoardPaint pieces,
  SceneArt art,
  Run run,
  double fraction,
) {
  if (pieces is! SundayInkPaint) {
    if (art.setting != null && pieces is ZenPaint) {
      ZenChapterPaint(pieces, art).draw(run, fraction);
    }
    return;
  }
  for (final piece in run.mechanic.pieces) {
    switch (piece) {
      case Masonry state:
        paintMasonry(pieces, art, state, run, fraction);
      case FaultLines state:
        paintFaultLines(pieces, art, state, fraction);
      case Switchboard state:
        paintSwitchboard(pieces, art, state);
      case Freight state:
        paintFreight(pieces, art, state, run, fraction);
      case Furnace state:
        paintFurnace(pieces, art, state, run, fraction);
      case Clockwork state:
        paintClockwork(pieces, art, state, run, fraction);
    }
  }
}
