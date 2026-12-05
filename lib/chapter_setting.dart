import 'dart:ui';

/// The two editions use independent subjects, palettes, and chapter names.
class ChapterSetting {
  const ChapterSetting(
    this.name,
    this.paper,
    this.pigment, {
    this.dark = false,
  });
  final String name;
  final Color paper, pigment;
  final bool dark;
}

const sundayPrintNames = {
  'flip': 'Mint Swoosh',
  'glass': 'Glass Shards',
  'color': 'Spot Color',
  'traffic': 'Racing Stripes',
  'swivel': 'Pivot Arcs',
  'trail': 'Ribbon Trail',
};

const sundaySettings = {
  'masonry': ChapterSetting(
    'Keystone Hoist',
    Color(0xfffdb075),
    Color(0xff823a34),
  ),
  'fault_lines': ChapterSetting(
    'Press Brake',
    Color(0xffefd6e7),
    Color(0xff56456e),
  ),
  'switchboard': ChapterSetting(
    'Patch Panel',
    Color(0xfffbaca5),
    Color(0xff574247),
  ),
  'freight': ChapterSetting(
    'Wharf Crane',
    Color(0xffa9cbd3),
    Color(0xff37576c),
  ),
  'furnace': ChapterSetting(
    'Firebrick Kiln',
    Color(0xfffcc22e),
    Color(0xff963f2b),
  ),
  'clockwork': ChapterSetting(
    'Brass Telescope',
    Color(0xffd0a4d8),
    Color(0xff4a426f),
  ),
  'needles': ChapterSetting(
    'Comet Bridge',
    Color(0xffe0eff1),
    Color(0xff46384b),
  ),
  'pulse': ChapterSetting(
    'Radio Observatory',
    Color(0xffffeabf),
    Color(0xff46384b),
  ),
  'passage': ChapterSetting(
    'Orbital Docks',
    Color(0xffdef0ec),
    Color(0xff46384b),
  ),
  'gravity': ChapterSetting(
    'Curved Station',
    Color(0xffeee6ef),
    Color(0xff46384b),
  ),
  'shield': ChapterSetting(
    'Rescue Hangar',
    Color(0xffffedd0),
    Color(0xff46384b),
  ),
  'stamp': ChapterSetting(
    'Engine Test Stands',
    Color(0xffe9efd9),
    Color(0xff46384b),
  ),
};

const zenSettings = {
  'masonry': ChapterSetting(
    'Persimmon Frost',
    Color(0xffe3eaf3),
    Color(0xffa34225),
  ),
  'fault_lines': ChapterSetting(
    'Kelp at Low Tide',
    Color(0xffc1e4df),
    Color(0xff355952),
  ),
  'switchboard': ChapterSetting(
    'Rain on Bamboo',
    Color(0xffdae0c8),
    Color(0xff405c43),
  ),
  'freight': ChapterSetting(
    'Maple Seeds',
    Color(0xffecc9c2),
    Color(0xff824626),
  ),
  'furnace': ChapterSetting(
    'Night Poppies',
    Color(0xff141e50),
    Color(0xfff0e4ba),
    dark: true,
  ),
  'clockwork': ChapterSetting(
    'Cicada Summer',
    Color(0xfff7e6ae),
    Color(0xff594921),
  ),
  'needles': ChapterSetting(
    'Stitched Marsh',
    Color(0xffe5e6de),
    Color(0xff333e45),
  ),
  'pulse': ChapterSetting('Sumi Ravine', Color(0xfff1eadf), Color(0xff333e45)),
  'passage': ChapterSetting(
    'Washi Mountains',
    Color(0xfff1e4cf),
    Color(0xff333e45),
  ),
  'gravity': ChapterSetting(
    'Rock Garden',
    Color(0xffeee7d9),
    Color(0xff333e45),
  ),
  'shield': ChapterSetting(
    'Lacquer Inlet',
    Color(0xff163b37),
    Color(0xffead8b4),
    dark: true,
  ),
  'stamp': ChapterSetting(
    'Woodblock River',
    Color(0xffe5e9de),
    Color(0xff333e45),
  ),
};
