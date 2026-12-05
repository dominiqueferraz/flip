# Beam Blips art library

Open [the visual index](index.html) to browse original panels, transparent sprites, surface samples, standalone vectors and game assets. Select a thumbnail to open the full-size asset.

## Source and reuse

- [Sources](sources/) holds the six original raster concept sheets at their original resolution, the editable fragment and standalone preview of the first three directions, and two additional clean background atlases. The latter were generated from the Pocket Parade and six-chapter Zen references to remove lettering and gameplay objects. They are companion artwork.
- [Library](library/) holds full-resolution panel splits, pixel crops and antialiased cutouts from the original drawings. The three initial web concepts have standalone SVG illustrations and boards, with their product colors resolved. The original interactive file preserves their other screens.
- [Game assets](../assets/art/) holds the twelve square scenery plates, six Zen portrait plates, two style previews, the Sunday Ink cover illustration and transparent character used by Flutter. The app draws time-dependent paths, collisions, mirrors and gates from the current level state. It can rotate the pieces and render a level at any supported size.
- [Extraction recipe](extract.py) records source names, pixel rectangles, cutout masks and panel order. Run it with Python 3 and Pillow with WebP support to recreate the raster library, runtime images and visual index. Edit the archived fragment for the original vector designs. Standalone SVG copies can also be edited directly.
- A named sprite retains the original shading and pose. Other original details can be recropped from the full sheets. The source sheets are flattened RGB images. The transparent edges in the cutouts are masks made during extraction.

The six studio and space chapters share six background plates per edition. Washi Mountains and Orbital Docks host both one-way passages and single-use floors. The runtime atlases [Zen studio pieces](../assets/art/sprites/zen-studio-pieces.webp) and [Sunday Ink space pieces](../assets/art/sprites/pocket-studio-pieces.webp) use 128-pixel cells. The board draws their orientation and state from the current beat. Zen uses the same foreground artwork on pale paper and dark lacquer.

See the [Zen drawing analysis](zen-study.md) for the sampled bead pigments, portrait composition, optical marks, and chapter-specific motion.

The Sunday Ink ball originated in the “Pocket Parade” image generated for Beam Blips. The brief called for a tomato-colored marble with expressive eyes and freckles, balanced on a turquoise pivot mirror. The archived [concept sheet](sources/pocket-parade.png) matches the saved generation (SHA-256 `e509c7e0a5db33ef5bc1fbd03aea30019fddc76ea15e51757124114f5c1b4ee1`). The extraction recipe crops the ball from the right-hand panel at (184, 725)–(246, 791). The renderer draws its reaction mouths, eyebrows and star pupils in code over that same print.

Time Garden uses six metallic timepieces and Press Time uses six Sunday illustrated scenes. The [approved concept sheet](review/timed-books.png) supplies the Press Time chapter vignettes. Time Garden pairs each portrait with a transparent print of the same instrument. The [portrait plates and piece sheets](sources/timed/) supply full-height scenes and seven pieces for each group and edition: ball, mirror, rebound block, spikes, launch dock, receiving well and glass. The board preserves the shared mirror pivot, launch direction, fracture, closed-well and collision cues. Run `python3 -c 'from art.extract import timed_book_plates; timed_book_plates()'` from the repository root to regenerate the runtime assets.

The [Home logo masters](sources/home/) pair each edition’s ball and mirror with its Beam Blips lettering. The extraction recipe trims transparent margins for the full-width Home display.

## Play styles

The launch dock faces the first move. Zen uses a brushed paper hood and a pale lip. Sunday Ink uses a mint housing with a cream rim and coral lining. Tapping sends the ball out of the empty mouth during the first half of the opening beat. Reduced motion shows the ball immediately on launch. The exit well is a wide oval cut into the board. Its far wall sits above a dark hollow, with a pale edge along the near lip. Sunday Ink uses the original printed ring around the cut. Slats cover a closed well. On arrival the ball sinks behind the near lip. Reduced motion goes straight to the empty well. Both styles share input timing, levels, goals and stars. The play style and speed are stored locally.

Sunday Ink grew from the original Pocket Parade drawing. The [Sunday Ink atlas](../assets/art/sprites/sunday-ink-pieces.png) holds the red character, its violet overprint, the faceted pickup, the exit ring, the mint paddle face and the plum rivet, from left to right. Each piece has its own 128-pixel cell. The Sunday Ink completion card pairs the chapter paper with an illustrated panel from the original cover. The score sits on cream paper, with honey-colored stars in plum ink and a mint Next button. The renderer places the rivet at the simulated reflection point and turns the face around it. The white-centered beam and pencil speed marks follow the character through turns. Reduced motion retains the character, route preview and occupied trail while removing the moving wake and impact accents.

Zen uses the chapter bead and blade cutouts from the original paper studies. The renderer follows the recent movement history with a short pigment wake extracted from each of the first five chapter paintings and draws the material details at the positions of the level pieces. Reduced motion keeps their resting silhouettes and removes the moving wake, impact flecks and transient pivot accents.

The [Zen sprite atlas](../assets/art/sprites/zen-pieces.png) has six chapter columns. The top two rows hold beads and mirror blades. The third supplies a Flip ripple, cleaned glass pane, gate post and trail bit. The fourth contains the five pigment wakes. The extraction recipe removes the example beam from the pane so the game can draw a fracture where an actual impact occurs.

| Chapter | Sunday Ink | Zen |
| --- | --- | --- |
| Flip | **Mint Swoosh** · Butter-yellow stock, turquoise swoosh and turning mint paddles with paired ink ticks | Indigo blade, open ink exit and concentric pivot ripples |
| Glass | **Glass Shards** · Celadon stock, white-edged panes with a branching crack and five flying splinters | Celadon bevels, cast shadows and a branching impact fracture |
| Color | **Spot Color** · Pink print pools, violet character overprint, marked tint rings and colored bars | Overlapping tint washes, marked rings and layered print bars |
| Traffic | **Racing Stripes** · Apricot racing stripes, striped lifting posts and a moving hazard with matching livery | Raised clay posts and sweepers casting directional shadows |
| Swivel | **Pivot Arcs** · Orange arcs on peach, honey-colored independent swivels and slotted hubs | Jointed brass blade with an amber fan that responds to contact |
| Trail | **Ribbon Trail** · Sky-blue stock, faceted pickups, and an ink-edged mint ribbon tracing occupied cells | A continuous ivory ribbon and paper-cut bits on midnight blue |

Daylight Works, Folded Signal, Occultation, Turntable, Afterglow, Milk Glass, Night Court, Stillwater and Passing Light remain available in the library as design references.


## Expansion settings

Each expansion has one independently composed portrait master per edition. Sunday Ink uses narrative screenprints. Zen uses persimmon branches, kelp, bamboo, maple samaras, moonlit ivory poppies and golden ginkgo leaves. The paper pigments, chapter thumbnails, board pieces, state cues, accessible descriptions and in-game copy follow the selected setting.

| Mechanic | Sunday Ink | Zen |
|---|---|---|
| Two-axis break | [Keystone Hoist](sources/expansion/pocket-masonry.png) | [Persimmon Frost](sources/expansion/zen-masonry.png) |
| Propagating break | [Press Brake](sources/expansion/pocket-fault_lines.png) | [Kelp at Low Tide](sources/expansion/zen-fault_lines.png) |
| Swapping barriers | [Patch Panel](sources/expansion/pocket-switchboard.png) | [Rain on Bamboo](sources/expansion/zen-switchboard.png) |
| Pushable pieces | [Wharf Crane](sources/expansion/pocket-freight.png) | [Maple Seeds](sources/expansion/zen-freight.png) |
| Lethal beat | [Firebrick Kiln](sources/expansion/pocket-furnace.png) | [Night Poppies](sources/expansion/zen-furnace.png) |
| Automatic reflection | [Brass Telescope](sources/expansion/pocket-clockwork.png) | [Cicada Summer](sources/expansion/zen-clockwork.png) |

The extraction recipe trims the outer rules and paper margins from the Sunday Ink backdrops. For Keystone Hoist it restores the paper and stonework beneath the two scalloped corner ornaments using the [corner artwork](sources/pocket-masonry-corners.png). Sunday Ink pairs the industrial scenes with six [chapter panels](sources/pocket-expansion-emblems.png) showing the chapter machinery in use. The second row of the Sunday Ink sprite atlas holds the [illustrated hardware](sources/pocket-expansion-hardware.png) in chapter order. The renderer draws cracks, switch positions, parked marks, heat warnings and countdowns over the printed parts.

Zen uses individual watercolor cutouts from the [expansion emblem sheet](sources/zen-expansion-emblems.png). The lower rows of the Zen board atlas hold the [botanical pieces](sources/zen-botanical-pieces.png). The gouache sheet includes both directions of parted fruit, curling and releasing kelp, open bamboo, a rain pool, loose and seated samaras, and three stages of a poppy. The painter places each state on its cell and adds live timing marks for poppies and ginkgo mirrors.
