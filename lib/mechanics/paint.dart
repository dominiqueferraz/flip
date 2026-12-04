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
  switch (run.mechanic) {
    case Masonry():
      paintMasonry(pieces, art, run, fraction);
    case FaultLines():
      paintFaultLines(pieces, art, run, fraction);
    case Switchboard():
      paintSwitchboard(pieces, art, run, fraction);
    case Freight():
      paintFreight(pieces, art, run, fraction);
    case Furnace():
      paintFurnace(pieces, art, run, fraction);
    case Clockwork():
      paintClockwork(pieces, art, run, fraction);
  }
}
