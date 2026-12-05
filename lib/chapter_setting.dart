import 'dart:ui';

/// The two editions use independent subjects, palettes, and chapter names.
class ChapterSetting {
  const ChapterSetting(
    this.name,
    this.paper,
    this.pigment, {
    this.dark = false,
    this.timedObstacles,
  });
  final String name;
  final Color paper, pigment;
  final bool dark;
  final ({String block, String spikes})? timedObstacles;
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
  'insane-1': ChapterSetting('AMS-02', Color(0xfff9ddba), Color(0xff602b3d)),
  'insane-2': ChapterSetting('Muon g−2', Color(0xfff3dfbb), Color(0xff425573)),
  'insane-3': ChapterSetting('STAR', Color(0xfff6cfb3), Color(0xff602d54)),
  'insane-4': ChapterSetting(
    'Super-Kamiokande',
    Color(0xffffdfa6),
    Color(0xff485359),
  ),
  'insane-5': ChapterSetting(
    'Pierre Auger',
    Color(0xffece3bc),
    Color(0xff5e593b),
  ),
  'insane-6': ChapterSetting('ATLAS', Color(0xffebd7ca), Color(0xff54415a)),
  'timed-stones': ChapterSetting(
    'Photo Finish',
    Color(0xffffe3b8),
    Color(0xffaa4836),
    timedObstacles: (block: 'track hurdle', spikes: 'track spikes'),
  ),
  'timed-terrace': ChapterSetting(
    'Departure Board',
    Color(0xffcde1d3),
    Color(0xff355a5c),
    timedObstacles: (block: 'railway sleeper', spikes: 'rail spikes'),
  ),
  'timed-pond': ChapterSetting(
    'Deep Time',
    Color(0xfff2d4a4),
    Color(0xff775634),
    timedObstacles: (block: 'sandstone block', spikes: 'fossil teeth'),
  ),
  'timed-channels': ChapterSetting(
    'Darkroom Timer',
    Color(0xffffcab1),
    Color(0xff71303b),
    timedObstacles: (block: 'film cartridge', spikes: 'cutter teeth'),
  ),
  'timed-crossing': ChapterSetting(
    'Time Zones',
    Color(0xfff5e7a8),
    Color(0xff355789),
    timedObstacles: (block: 'map block', spikes: 'compass points'),
  ),
  'timed-daybreak': ChapterSetting(
    'Final Edition',
    Color(0xfff5cbb6),
    Color(0xff78463d),
    timedObstacles: (block: 'type block', spikes: 'metal type teeth'),
  ),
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
  'insane-1': ChapterSetting('The Veil', Color(0xffe1dfe0), Color(0xff4e4965)),
  'insane-2': ChapterSetting('Totality', Color(0xffeae4d7), Color(0xff5c5049)),
  'insane-3': ChapterSetting(
    'Dust and Ion',
    Color(0xffebdcd9),
    Color(0xff6c4149),
  ),
  'insane-4': ChapterSetting(
    'Quasar Jet',
    Color(0xffe0e3e7),
    Color(0xff405973),
  ),
  'insane-5': ChapterSetting(
    'Island Galaxy',
    Color(0xffe9dfeb),
    Color(0xff664e74),
  ),
  'insane-6': ChapterSetting(
    'Event Horizon',
    Color(0xffe7dedc),
    Color(0xff58414e),
  ),
  'timed-stones': ChapterSetting(
    'Sundial',
    Color(0xfff5e4cd),
    Color(0xff504653),
    timedObstacles: (block: 'dial block', spikes: 'gnomon points'),
  ),
  'timed-terrace': ChapterSetting(
    'Water Clock',
    Color(0xffc3e7df),
    Color(0xff174e59),
    timedObstacles: (block: 'copper cistern', spikes: 'copper spikes'),
  ),
  'timed-pond': ChapterSetting(
    'Hourglass',
    Color(0xff263862),
    Color(0xfff8d998),
    dark: true,
    timedObstacles: (block: 'platinum counterweight', spikes: 'crystal points'),
  ),
  'timed-channels': ChapterSetting(
    'Candle Clock',
    Color(0xff763730),
    Color(0xffffddad),
    dark: true,
    timedObstacles: (block: 'wax block', spikes: 'hour pins'),
  ),
  'timed-crossing': ChapterSetting(
    'Incense Clock',
    Color(0xffdee6c8),
    Color(0xff365344),
    timedObstacles: (block: 'incense seal', spikes: 'bronze points'),
  ),
  'timed-daybreak': ChapterSetting(
    'Pillar Clock',
    Color(0xffdfcedf),
    Color(0xff48384d),
    timedObstacles: (block: 'gear housing', spikes: 'escapement teeth'),
  ),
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
