import 'package:flutter/widgets.dart';

import 'catalog.dart' show studioChapters;
import 'chapter_setting.dart';

enum PlayStyle {
  pocket('Sunday Ink'),
  zen('Zen');

  const PlayStyle(this.label);
  final String label;
}

class SceneArt {
  const SceneArt(this.style, this.chapter);
  static const zenDayInk = Color(0xff253449);
  final PlayStyle style;
  final String chapter;

  bool get insane => chapter.startsWith('insane-');
  bool get timed => chapter.startsWith('timed-');
  bool get studio => timed || studioChapters.contains(chapter);
  String get pieceAtlas => timed || insane
      ? 'assets/art/sprites/${style.name}-$chapter-pieces.webp'
      : studio
      ? 'assets/art/sprites/${style.name}-studio-pieces.webp'
      : 'assets/art/sprites/${parade ? 'sunday-ink' : 'zen'}-pieces.png';
  bool get parade => style == PlayStyle.pocket;
  ChapterSetting? get setting =>
      (parade ? sundaySettings : zenSettings)[chapter];
  String chapterName(String catalogName) =>
      setting?.name ??
      (parade ? sundayPrintNames[chapter] : null) ??
      catalogName;
  bool get dark =>
      setting?.dark ?? (!parade && (chapter == 'swivel' || chapter == 'trail'));
  String get detailArt =>
      'assets/art/sprites/${style.name}-$chapter-detail.webp';
  String get zenEmblem => setting == null
      ? 'assets/art/sprites/zen-$chapter-animal.webp'
      : detailArt;
  String get backdrop => 'assets/art/backdrops/${style.name}-$chapter.webp';
  Color get paper =>
      setting?.paper ??
      Color(
        parade
            ? switch (chapter) {
                'glass' => 0xffb7ead1,
                'color' => 0xffffc5d6,
                'traffic' => 0xffffc18d,
                'swivel' => 0xffffc4a6,
                'trail' => 0xffb8e4ee,
                _ => 0xffffdf7c,
              }
            : switch (chapter) {
                'glass' => 0xffd4e3db,
                'color' => 0xffe0cfe3,
                'traffic' => 0xffe3a479,
                'swivel' => 0xff412b3e,
                'trail' => 0xff183455,
                _ => 0xfff1eadf,
              },
      );
  Color get dialogPaper => parade
      ? const Color(0xfffffaf0)
      : dark
      ? Color.lerp(const Color(0xff262d31), paper, .22)!
      : Color.lerp(const Color(0xfffaf9f2), paper, .13)!;
  Color get ink => parade
      ? const Color(0xff45213d)
      : dark
      ? const Color(0xfffbecd2)
      : zenDayInk;
  Color get mirror => Color(
    parade
        ? 0xff68d5ba
        : dark
        ? 0xffdbcba8
        : 0xff364f58,
  );
  Color get goal => Color(dark ? 0xffa7ead7 : 0xff126351);
  Color get amber => Color(dark ? 0xffffc76d : 0xff975006);
  Color get violet => Color(dark ? 0xffd8baff : 0xff6843a0);
  Color get danger => Color(dark ? 0xffffa58c : 0xffa5363a);
  String? get headingFont => parade ? null : 'Georgia';

  TextStyle heading(double size) => TextStyle(
    fontSize: size,
    fontFamily: headingFont,
    fontFamilyFallback: parade ? null : const ['serif'],
    letterSpacing: parade ? -1.3 : -.7,
    fontWeight: parade ? FontWeight.w900 : FontWeight.w500,
    color: ink,
    height: 1.05,
  );
}
