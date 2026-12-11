import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'sunday_ink_paint.dart' show SundayInkPaint;

final _secondsAbbreviation = RegExp(r'\b(\d+)s\b');

String spellOutSeconds(String text) =>
    text.replaceAllMapped(_secondsAbbreviation, (match) {
      final seconds = match[1];
      return '$seconds ${seconds == '1' ? 'second' : 'seconds'}';
    });

RoundedRectangleBorder gameControlShape(
  SceneArt scene, {
  BorderSide side = BorderSide.none,
}) => RoundedRectangleBorder(
  side: side,
  borderRadius: BorderRadius.circular(scene.parade ? 8 : 16),
);

ButtonStyle gameActionStyle(
  SceneArt scene, {
  bool primary = false,
  double horizontalPadding = 14,
}) {
  final ink = scene.parade ? SundayInkPaint.ink : scene.ink;
  return OutlinedButton.styleFrom(
    foregroundColor: primary && !scene.parade ? scene.paper : ink,
    backgroundColor: primary
        ? (scene.parade ? SundayInkPaint.mint : ink)
        : scene.paper,
    minimumSize: const Size(48, 48),
    padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 8),
    iconSize: 20,
    side: BorderSide(color: ink, width: scene.parade ? 2 : 1),
    shape: gameControlShape(scene),
    textStyle: TextStyle(
      fontFamily: scene.headingFont,
      fontWeight: scene.parade ? FontWeight.w700 : FontWeight.w500,
    ),
  );
}
