# Beam Blips · Product requirements

Draft 1 · 29 November 2026

**How to read this.** Each section marks its requirements:

- **Decided** came from the owner's feedback on earlier prototypes.
- **Proposed** is a recommendation to confirm. Nothing built yet depends on it.
- **Prototype** describes what the included build does today.

## Product

A light moves across a small board and never stops. One tap flips every mirror at once. You can't turn a single mirror, so each tap that helps in one place changes every other turn ahead.

| | |
|---|---|
| Player | Casual. Plays in short sessions, one thumb, often with sound off |
| Session | 20 to 60 seconds a level, five minutes a sitting (proposed) |
| Platforms | iPhone and Android in portrait. iPad supports all orientations and resizable windows. |
| Online | None needed (proposed) |

### Why it exists

Beam Blips is built for short, one-thumb sessions. The light keeps moving while the player decides when to turn the mirrors together.

### Pillars

1. **One tap, every mirror.** The shared tap is the game. If a level plays the same with mirrors that flip separately, it isn't a Beam Blips level.
2. **Always moving, always readable.** The dotted path shows where the light goes next. Players choose when to tap. They don't guess what a tap will do.
3. **Mistakes are detours.** A wrong turn costs a few seconds. It shouldn't cost the level.
4. **Every chapter plays differently.** A chapter changes what you are trying to do, beyond adding an obstacle.

### Decisions so far

| Requirement | Status | Reason |
|---|---|---|
| One light only | Decided | Two lights were extremely hard for casual players |
| Slower beats with a speed choice | Decided | The first beats were too fast |
| Recovery from mistakes | Decided | An earlier version had none and was too hard |
| Variety across levels | Decided | The original idea needed more variation |
| Obstacles and moving parts | Decided | Give the player decisions about arrival time |
| Standalone game | Decided | Established 29 November 2026 |
| Visible linkage between mirrors | Proposed | Nothing on screen shows that mirrors move together |
| Sunday Ink and Zen play styles | Decided | Players choose their visual style and share Classic progression across both |
| No pickups and no tap goals | Proposed | Keep the shared tap central to progression |

## How to play

1. In Classic and Challenge, hold before launch to preview the chapter artwork. Sunday Ink centres the complete print on matching paper. Zen keeps its proportions and crops at the edges as needed. Release to return to the board. Tap to launch the light. In Time, tap an unseen lesson to start. Other races launch on entry.
2. Tap anywhere outside the controls to flip every mirror. The light keeps moving. The companion illustration, text, margins and gap all accept play taps. Tapping a star target opens Pause.
3. During Classic and Challenge play, hold to slow time. In Time, holding keeps the pace fixed. Tap 2× to restart at the other pace. During play, all books count the initial press as one input.
4. Meet the level's goal, shown in one line above the board.

**Decided:** there is one input. Anything else on screen is a menu.

## Rules

The supplied prototype defines the starting rules. The Flutter app uses portrait adaptations of the prototype levels and a pure Dart beat simulation. Board data takes precedence if a goal sentence and its layout disagree.

### Time and movement

- The board is a grid. One **beat** moves the light one cell.
- Play speeds are Slow (2.2 beats per second), Normal (3), Fast (4.2) and Super Fast (6). In Classic, holding for more than 0.26 seconds plays at 30% speed. Challenge uses the same hold threshold and slows to 12%. Time has its own pace control. It doubles the shared movement and board beat from three to six beats per second.
- In Classic and Challenge, the first tap launches and flips nothing. Gates and sweepers start with the launch. Time launches on entry and after each restart unless a first lesson is waiting for a tap.
- A tap takes effect at once. A mirror's direction is read when the light reaches its cell, so a late tap still counts until the beat ends.

### Parts

| Part | Rule |
|---|---|
| **Linked mirror** | Turns the light 90°. Every linked mirror flips on each tap |
| **Amber mirror** | Ignores taps. Turns the light, then flips itself, on every hit |
| **Wall and edge** | Reverse the light. The bounce takes one beat and ends in the same cell. A mirror in that cell is hit again |
| **Glass** | Reverses the light once, then it is gone |
| **Tint ring** | Sets the light's color to ivory or violet. Light starts ivory |
| **Bar** | Passes its own color. Reverses the other |
| **Gate** | Opens and closes on a fixed beat. A closed gate reverses the light. It is checked on the beat the light would enter |
| **Sweeper** | Moves back and forth along a line, one cell a beat. Touching it restarts the level |
| **Tunnel** | Two linked mouths. The light leaves the other one in the same direction |
| **Latch** | Needs a set number of passes |
| **Bit** | Ordinary bits collect on contact. On all tint boards, violet diamonds and ivory dots collect only when the light matches them. A mismatch leaves the bit in place. On trail boards, each unnumbered pickup adds two cells of trail |
| **Launch dock** | Its arrow shows the initial heading. On the launch tap the ball emerges through the mouth. The empty dock stays on the starting cell |
| **Numbered pickup** | Collect brush-circled numbers in Zen and bursts in Sunday Ink. Finish the current group to activate the next one. Every numbered group is required. |
| **Exit well** | Its shutter opens when the board requirements are met. Entering the open well ends the level |
| **Wrapping edge** | The light leaves one side and enters the opposite side on 28 boards, starting in Trail |
| **Trail** | Crossing your own trail restarts the level. Of the 36 trail boards, eight have closed edges |

### Expansion pieces

The new settings have independent illustrations, interactive pieces, level names, objectives and instructions in each edition. Both use the same beat simulation and saved stars.

| Sunday Ink setting | Zen setting | Interaction |
|---|---|---|
| Keystone Hoist | Persimmon Frost | A brick or frosted fruit rebounds the light. One horizontal and one vertical hit clear it. The crack shows the remaining axis. |
| Press Brake | Kelp at Low Tide | Strike the seam head or curled kelp tip to start a break. The light rebounds. One more cell opens on each following beat, before the light enters. |
| Patch Panel | Rain on Bamboo | Enter a switch or ripple pool to exchange the two sets of solid and passable barriers. A rebound on the same cell leaves their state alone. |
| Wharf Crane | Maple Seeds | Hit a crate or winged seed to push it one free cell. The light rebounds even if the push is blocked. Cover all sockets or leaf impressions to open the well. |
| Firebrick Kiln | Night Poppies | The vent glows or bud swells one beat before danger. Ending a beat on a firing vent or open flower extinguishes the light and restarts the board. |
| Brass Telescope | Cicada Summer | A dial or dew marks count down to the next automatic turn. On its change beat, the mirror or wing turns before it reflects the arriving light. |

### Studio and space chapters

| Zen setting | Sunday Ink setting | Shared rule |
|---|---|---|
| Stitched Marsh | Comet Bridge | Entering a needle or crystal tile punctures the ball and restarts the board. A coat absorbs one puncture. |
| Sumi Ravine | Radio Observatory | Dots mark a safe beat. Dashes warn one beat before a solid line. Ending a beat anywhere on the solid line restarts the board, including during a rebound. |
| Washi Mountains | Orbital Docks | Enter the open inlet to arrive at the closed outlet on the same beat with the same heading. The outlet can also be crossed normally. A longer route can reach extra pickups. An intact tile supports the ball through a rebound. Leaving it opens a permanent gap for that attempt. Returning to the gap restarts the board. |
| Rock Garden | Curved Station | Shafts start downward and set the heading on entry. Each entry into a notched ring reverses every shaft until the next ring or retry. |
| Lacquer Inlet | Rescue Hangar | A coat protects against one puncture. Passing a second coat while protected leaves it available. Beams and gaps still restart the board. |
| Woodblock River | Engine Test Stands | The arrival beat selects the state. An active stamp or nozzle sets the heading to its arrow. On a quiet beat the ball continues straight. |

Each group has five teaching boards followed by fifteen mixed boards. Both editions use the same beat counts, orientation cues, objectives and challenge routes. Help in Pause groups the book’s mechanics into tabs with one illustrated topic per page in the current edition. Categories, previous and next arrows, and a topic count make every page reachable. A visible scrollbar and “Scroll for more” cue identify explanations that extend below the page. Classic opens at the active chapter’s topic. Time and Challenge open with their book rules, and Done returns to Pause.

### Finishing

A level ends when its chapter requirements are satisfied, every latch is full, every pane is broken, every required bit is collected, and the light reaches the exit if there is one.

**Implemented.** Every clear unlocks the next board. Par counts mirror flips after launch. The opening three Classic boards award Finish, a route challenge and par. From Twice Round (1.4) onward, each board awards two route challenges and par. Any of those boards can be cleared without stars. The opening pickup can be missed. Each pair of route and par awards has a replay that earns one without the other. Players keep the union of stars earned across clears, including stars already saved before a target changed. Both editions use the same targets at every speed.

- **Pickups.** Take every optional pickup in one clear. A detour can require extra flips or a return in the matching tint.
- **Bounces.** Keep counted rebounds within the listed allowance. Walls, closed barriers and pushing a crate count. Breaking glass is free. Boards that require a push can allow several rebounds.
- **Edge crossings.** Each successful wrap counts once. A zero-crossing target calls for a route entirely inside the board.
- **Shortcuts.** Reach the exit without using the indicated tunnel or one-way inlet. Moving across the outlet still qualifies.

Optional pickups mark alternate lanes on verified winning paths throughout the campaign. Shapes include lines, corners, paired lanes, forks, staircases, crosses and rings. Ordinary bits collect on contact. The existing board objective determines whether they earn the pickup star or are required to finish.

All 36 tint boards put a steering decision before the first ring. Each opening lane leads to a piece that matters during the run. Every clear requires changing tint at each ring and crossing every bar. Each bar and pickup can also be approached in the wrong tint. No star is automatic. Color returns in Traffic, Swivel, Fault Lines and Furnace, then twice per chapter from Needles through Stamp. Across Classic, 26 boards combine `optBits` with an explicit `bounceLimit` to reward keeping within that limit, taking all pickups and meeting par. Ten boards use `splitTints` to reward collecting all ivory dots, collecting all violet diamonds and meeting par. Complete each set within one clear. A saved clear is independent of the three award slots. A previous Finish star keeps its slot.

Color uses a row of three violet bits on Stained Glass and a ring of four ivory and four violet bits on Violet Fringe. Authors can place ordinary (`o`), ivory (`I`) and violet (`V`) bits directly in the level grid. Players can collect them across multiple passes in any order.

### Numbered pickups in Classic

Classic has 63 ordered boards out of 360 (17.5%). Each chapter has three or four, with the first five slots free of ordered pickups and at least two other boards between sequences. There are 34 two-group routes and 29 three-group routes. Nine use tint matching.

The grid encodes pickups as ①, ② and ③. Groups start at 1 with no gaps. Collect the members of a group in any order. The last pickup in a group immediately activates the next group. Waiting numbers stay in place when crossed. Waiting numbers have no brush circle in Zen and appear on round discs in Sunday Ink. The well stays closed until all groups and other requirements are complete. Restarting restores every group. Plain pickups retain their own requirements. Only plain pickups grow a trail. A waiting number blocks a crate until collected, then leaves open floor.

Boards with rings and bars can specify `numberedTints` in group order, one tint per group. The wash behind the numeral in Zen and the printed fill in Sunday Ink show the required tint, violet or ivory. The number shows the order. An open brush circle or a comic burst marks the active group. Both the active group and the current tint must match on contact. Otherwise the pickup stays available for a later pass. Only unnumbered diamonds and dots count toward the separate color stars.

| Board | Return route | Par |
|---|---|---|
| Flip 12, Round Trip | The launch lesson introduces the active pair of 1s. Reach both sides of the circuit, then revisit the 2 beneath the dock. | 2 |
| Glass 14, Second Window | Break the pane, visit both halves of the board for the 2s, then return to the launch lane for 3. | 3 |
| Color 12, Two Coats | Pass the first 1 in ivory, turn violet and loop back for both 1s. Reach the 2 in ivory. | 5 |
| Color 20, Overprint | Return through each numbered lane after changing tint to violet, ivory and violet again. | 6 |
| Swivel 20, Double Take | The amber mirror changes the upper route between visits. Collect a pair in each of three groups and find the lower exit. | 5 |

All boards keep their IDs and saved awards. The game remembers which boards the previous order unlocked, including successors of zero-star clears. Each new lesson has its own key so players who cleared the earlier layout can see it. See the [solution audit](docs/solution-audit.md) for the current order and effort estimates.

### Classic route stars

On 321 boards, `routeGoal` replaces Finish in slot one. A numeric `starLimit` or a `pickupSide` specifies a board’s target where needed. The 36 tint boards continue to use their paired challenges. Preserve the old slot when reading saved stars. Save completion even when a clear earns no stars. Time and Challenge keep their own rules.

- Eight boards use `cleanSequence`. Count bounces only between collecting the first and last numbered pickups. Breaking glass is free, as elsewhere. The window includes travel between two members of the same group.
- Eleven boards use `pickupsBeforeOne`. Collect every plain pickup before taking the first member of group 1. Passing through a waiting number has no effect on either challenge. The plain pickup star is still available if the player gathers the plain pickups later.
- A hit is a reflection, including a reflection on the same pivot after rebounding. “Every” counts distinct mirrors. A latch pass requires entry, even after the latch is full. First and last pickup targets point to a unique extreme in the indicated direction.
- A bank needs actual contact with the named wall. An open-gate route must pass a gate and avoid closed-gate rebounds. A close pass ends the beat one square away horizontally or vertically. Each beat beside a tip counts.
- A two-hit break allows no repeated strike on the same axis. A seam crossing needs entry into a released tile. Count each wall swap, including a switch at an outlet.
- A bounce limit attached to an action ends with its last occurrence. For cargo, count every bounce up to and including the final push. For glass, count rebounds before the last pane breaks. For a “before a bounce” goal, complete the named action at least once and make the last such contact before any counted rebound.
- Warning crossings use the occupied cell on the beat before danger. Both angles, directions or states must occur on one clear. A shield must absorb a puncture to count as spent. Breaking a floor requires leaving it.

The [route tests](test/rules_test.dart) require a zero-star clear and separate outcomes for the first target versus each of the others. The [mechanic checks](test/route_mechanics_test.dart) include wrong turns and missed windows on both introductions and later combinations.

## Chapters

**Implemented:** eighteen browsable chapters of 20 levels. The original six chapters keep their opening board IDs. The next six introduce the expansion pieces. The final six follow the studio and space order above.

| Chapter | Goal | New decision |
|---|---|---|
| **Flip** | Reach the exit | Which mirrors do I want flipped when the light arrives? |
| **Glass** | Break every block | Which way will the bounce send me? |
| **Color** | Carry the right tint | In what order do I visit the rings? |
| **Traffic** | Get past moving parts | When do I arrive, and how do I waste a beat? |
| **Swivel** | Use mirrors that flip themselves | What will this mirror be on my next pass? |
| **Trail** | Collect every bit | Where will my own path be in the way? |

| Levels | Role in the playable catalog |
|---|---|
| 1–4 (1–5 in studio and space) | Introduce the chapter rule on portrait boards. |
| 5–19 (6–19 in studio and space) | Alternate compact boards and longer routes. Revisit the chapter rule through different objectives and optional star routes. |
| 20 | Finish with an extended route that combines the chapter rule with a return trip, timed crossing or locked well. |

**Returning pieces.** Keep the opening lesson focused. After that, combine earlier pieces with the current rule on routes players can finish. From Needles through Stamp, every board in slots 6–20 includes a returning mechanic. See the [mechanics distribution](docs/solution-audit.md#returning-mechanics) for the counts and route checks.

**Books.** Home offers Classic, Time and Challenge. Classic retains the eighteen chapters, route rewards and unlocks described here. Launching the first Classic board unlocks Time across editions, even if the player leaves before finishing. The Time book contains 120 additional boards in six groups of twenty. Each edition remembers its own stars, unlocks and saved position. Existing shared timed saves seed both editions. The three Normal stars measure active stopwatch time from launch through arrival. Inclusive cutoffs are 10, 12 and 15 seconds for three, two and one. Later clears advance with zero stars. The separate 2× star requires a clear in 5 seconds or less at double pace. Both speeds show actual elapsed seconds with pauses, background time and the finish animation excluded. Time defaults to Normal. An unseen obstacle lesson waits at beat zero for a launch tap. Replays and other races launch automatically. Switching pace starts a new attempt from beat zero. The pace stays selected through retries and Next until you return Home. Holding has no speed effect. The first use of 2× shows a lesson that pauses play until the player chooses their pace. The level’s star targets and illustrated Help show all four stars. The race runs continuously through mirror contacts. The fastest routes take 26–29 beats, with multiple linked turns and slower recovery routes. Later chapters tighten the margin and demand more changes of mirror angle. Blocks and spikes appear from the opening chapter. Glass first appears at 2.3 and returns in every later chapter. A block rebound is necessary for a three-star finish on 4, 4, 5, 6, 7 and 8 boards respectively. Every linked mirror, block and spike can be reached. Turning at every contact or at a fixed interval in the tested range misses the three-star cutoff.

**Returning obstacles in Time and Challenge.** In each book the first timed gate appears at 1.5, the first sweeper at 2.5 and the first pulsed beam at 3.4. Teach each once per book and edition, before launch. Include each active obstacle once in every five-level section and at most one per board. Each appears on the fastest recorded race or the clean par route. A closed gate reverses only the incoming ball. Sweepers test motion between beats and beams check occupied cells on the firing beat. A hit ends the attempt. Time restarts immediately after the collision feedback and Challenge returns all balls to their launch docks. Docked balls are safe. These obstacles add no star targets or exit requirements.

**Challenge.** Launching the first Classic board in either edition unlocks Challenge for both editions. Until then, Home shows a locked book with the prerequisite. Challenge lessons cover multi-ball play and its star targets. The book adds six groups of twenty boards with a shared layout and separate stars, unlocks and saved positions for each edition. Zen uses the astronomy illustrations and Sunday Ink uses the six particle experiments. One launch starts all marked balls on the same beat. Every tap flips the linked mirrors for every ball. Crossing paths and sharing an exit are allowed. On the 47 boards with gated exits, collect all required diamonds to open them. A docked ball stays at rest while the others travel. Chapters one through three use two balls, and chapter four introduces the third. Boards progress from paired turns to staggered arrivals, shared-mirror handoffs, and three independently timed paths. On the recorded final chapter routes each ball leads at least one flip, and some balls must pass through before the next flip. A rebound-free finish requires two different balls to use the same mirror at opposite settings on 0, 4, 7, 11, 15 and 20 boards across the six chapters. Depending on the board, the minimum for a rebound-free clear is four to seven flips. The authored routes use uneven timing. Every authored flip window spans at least three beats (1.0 second at Normal pace, approximately 0.71 seconds at Fast and 0.5 seconds at Super Fast). Previous stars, unlocked boards and saved positions survive the reorder in each edition. The full board stays visible. Finishing awards one star and unlocks the next board. Finishing without hold slowdown and finishing without any wall, edge or closed-gate rebound each awards an independent star. All 120 boards award a fourth star for finishing within par. The 73 boards with open exits also offer a fifth star for an optional pickup on a detour. Any ball can collect it. The completion card shows all stars earned across clears. Speed preferences apply in Classic and Challenge.

**Progression.** Flip 1 starts unlocked. Each chapter teaches its mechanic on an approachable board, then layers on longer routes, tighter timing and more pieces to track. A saved clear unlocks the next level in catalog order, even without a star. Completing level 20 opens level 1 of the following chapter. Stable board IDs preserve earned stars, and existing saves keep their previously unlocked levels after a reorder. The chapter browser marks locked levels with a padlock. Average estimated effort rises across four groups of five within each chapter. Time and Challenge also rise across their six chapters. Classic keeps the teaching sequence and allows easier chapters when the mechanic changes. See the [solution audit](docs/solution-audit.md) for measurements and limitations.

## Level requirements

These are the targets for release levels. The prototype audit measured the rows marked **auto** and used the first three as acceptance checks.

| Requirement | Auto | Target | Prototype |
|---|---|---|---|
| Solvable, and par matches the solver | Yes | Every level | 24 of 24 |
| Every tap in the par route has a window of at least 2 beats | Yes | Every level; 3 in the first three levels of a chapter | 24 of 24 at 2. Color 2 and Traffic 2 miss the stricter target |
| Second star reachable, no win without a tap | Yes | Every level | 24 of 24 |
| **Shared tap matters:** the fewest taps differ from the fewest if mirrors flipped separately | Yes | Every level after a chapter's second | 14 of 24 |
| Random tapping wins less than 40% of runs | Yes | Every level after a chapter's second | 15 of 24 overall |
| Random tapping loses less than 10% of runs | Yes | Every level | 21 of 24 |
| Needs at least two taps | Yes | Every level after a chapter's second | 14 of 24 |
| Removing the chapter's part breaks or shortens the solve | Partly, in the generator | Every level | Not measured for all |
| Winnable from any state a player can reach without losing | Not yet | 95% of sampled states | Lower in Traffic 2, Trail 2 and Trail 4 |

The shared-tap test compares the fewest taps with linked and independent mirrors. Equal counts can still hide different routes, so review the play before cutting a level.

### Levels to fix first

- **Shared tap changes nothing by this test:** Flip 2 and 3, Glass 2 and 3, Color 1, 3 and 4, Traffic 1 and 4, Trail 1.
- **Almost wins itself:** Traffic 1 (93% of random runs) and Traffic 4 (88%). The gates barely matter.
- **Too punishing:** Trail 4 loses 75% of random runs, Traffic 2 loses 45% and Trail 2 loses 27%.

The full table is in the [prototype level audit](docs/level-audit.md#original-landscape-prototype).

**Catalog note.** Sorted ends at the well on the right edge. Its objective follows the authored board and its win condition.

## Recovery

**Decided:** casual players must be able to recover.

**Prototype:** walls, edges, gates, bars and glass all bounce the light back. Sweepers, the trail and active furnace cells restart the level after 0.7 seconds.

**Proposed:** remove instant restarts.

- A sweeper knocks the light back the way it came.
- Crossing the trail cuts it there and returns the lost bits to the board.
- **Rewind** takes the light back to just before the last tap. It is free. It clears no stars already earned, but the current run can't earn the third star.

After this, nothing in the game ends a run.

## Difficulty

- Add one new idea at a time. Never add a new part and a tighter window together.
- Raise difficulty through more mirrors that disagree, then through order, then through timing. Use timing last.
- Verify par and the route star independently. Look for a low-tap solution that misses a pickup, uses a shortcut or needs an extra rebound. Keep the launch and first flip easy to read on teaching boards.
- Offer a hint after two restarts or 45 seconds: mark the cell where the next useful tap falls. A second hint plays the next two taps as a ghost (proposed).

## Look, sound and feel

**Implemented:** Players choose Sunday Ink or Zen on first launch and can change the style from Home or Pause in Settings. The styles share authored boards, timing and challenges. Classic stars are shared across styles. In narrow windows the framed playfield sits between the heading and status. The chapter illustration fills the screen behind the heading, course and controls. The border stays fixed as pieces scroll inside it. All columns stay visible. Short boards spread their row centers through the available height. On longer boards, the camera starts following the ball halfway down the viewport and stops at either end of the course. Home offers the edition’s books, Settings and a text-only About link. Settings contains General, Music and Achievements tabs. Opening a book scrolls to the chapter containing its saved level. Opening a chapter reveals its saved level or the next unlocked, unfinished level. Tap a level to play. A clear saves the next level for the next visit. The Book shortcut opens the current book at the active chapter. The Chapter shortcut opens that chapter at the active level. Tapping a chapter shows its levels and their retained stars. In the stacked Zen layout, Home, Book, Chapter and Pause form a two-by-two group on the right of the footer. The chapter illustration sits on the left. Centered between the illustration and navigation, the chapter name and level number share a small-caps line above the Georgia level title. The tap count and star button sit side by side below it. In Time, the 2× control sits at the top right. These areas stay in the same positions across levels. Sunday Ink groups the four navigation icons on the left and places its stars centered beneath the small-cap Par label in the header. The opening bubble gives tapping to launch and holding to view the artwork separate illustrated rows. In Flip 1, the pickup and slowdown lesson appears at the first mirror. The light pauses one cell before the first linked mirror if the player has yet to flip. The first flip completes this prompt and resumes the run. On Classic and Challenge levels that introduce other mechanics, a bubble explains the new rule while the light waits at the dock. Tapping launches at beat zero. Each edition remembers an acknowledged lesson on replay. Previously cleared levels skip the tutorial. The play footer shows the tap count. Collision messages appear on the board. The star requirements show the route challenge and tap target. Opening Book or Chapter during play pauses the run. The pause card shows the objective beneath the level title, followed by the level’s challenge stars. Resume, Restart and the Reset level stars trash icon share a row on every level, including before the first clear. Confirming clears that level’s stars and restarts the board. Time launches automatically except when a new lesson is waiting for a tap. Classic resets apply to both editions. Time and Challenge resets apply to the current edition. Unlocked levels stay open. Cancel returns to the paused run. Home, Book, Chapter, Help and Settings share an icon strip below the buttons. Timed clears show the elapsed time beside “Cleared” on one line. After the ball settles, a modal completion dialog shows the level’s retained challenge stars and offers Home, Book, Chapter, Next and Retry. Each clear adds newly earned stars to the saved set. New stars appear in order, with a gentle fade in Zen and a small bounce in Sunday Ink. Previously earned stars are filled when the dialog opens. Reduced motion shows the saved result immediately.

In portrait, each edition keeps its own board frame across levels. Zen sizes its objective strip from the opening level and keeps the same nine-row grid spacing on deeper courses. Sunday Ink reserves space for its illustrated heading. Short windows use smaller bands. The opening prompt leaves the exit visible. Challenge floats its opening lesson between the launch lanes.

Wide windows centre the board and companion panel as a pair. Both panes share a vertical midpoint. Where space permits, the gap falls on the display centreline and opposite safe margins match. The panel shows the chapter illustration, objective, earned and available star targets, live status and controls. Tutorial bubbles float across the gap towards the companion. Showing or dismissing a tip leaves both panes and the controls in place. Tap the targets to pause. On short windows or at larger text sizes the reading area scrolls independently of the controls. Home pairs the logo and settings with the books. Changing window size preserves the level, paused lessons and progress. Artwork previews preserve the proportions of the original illustrations.

In the stacked layout, the Sunday Ink header places the chapter name and progress marks on the upper left, with par and stars on the upper right. The level title and objective each have a full-width line beneath them. Each play screen and level entry shows the three saved stars. During play, tapping the par or stars opens Pause with the three labeled star targets. In the level list, the stars belong to the level entry. Sunday Ink uses the original red character, striped mint paddles and a white-centered red beam. Its chapter pieces progress through breakable glass, violet overprints, striped traffic barriers, honey-colored swivels and a mint ribbon. Zen uses a sparse bead and chapter-specific materials, from ink on ivory in Flip to deep blue paper in Trail. Linked mirrors give simultaneous tap feedback in both styles. The path uses the simulation to show the current course. Zen uses a few near-field dots and a fine optical line in the first five chapters. Both styles show the bead centered on the mirror axle at reflection. The [art library](art/README.md) records the chapter progression and preserves the original sketches.

**Proposed for playtesting:** Compare the current forecast with a faint second forecast for the flipped state. Test legibility with the full set of parts in each style.

**Haptics.** Launch, turns and docking give a light tap. Flips and pickups click, bounces give a firmer tap, collisions give a heavy impact and a clear gives a success pulse. Only the highest-priority feedback plays on each live beat. Haptics start on and can be switched off separately from sound for both editions together.

**Sound effects.** Launch and flips play short pitched ticks. Mirror hits, pickups, latches, glass, color changes and tunnels use the starter’s pentatonic palette. A low buzz marks a collision and four rising notes mark a clear. The expansion boards add cues for cracking and clearing bricks, advancing seams, switching walls, pushing and parking cargo, approaching vents and clock mirrors. A descending pair marks slow motion and a rising pair marks an exit opening. Sound starts on and can be switched off for both editions together.

**Music.** Compose each chapter soundtrack as a seamless one-minute loop with a matching opening and closing phrase. Flip pairs Zen’s “Meadow After Rain” with Sunday Ink’s “Short Fuse.” Glass pairs “Window Light” with “Under Tonnage,” Color pairs “Bent Grass” with “Redline Proof,” and Traffic pairs “Miles Between Words” with “No Shoulder.” Zen uses recorded rain, wine-glass tones, wind, and indistinct conversation in those chapters. Swivel pairs “Amber Orbit” with “Ratchet Teeth,” and Trail pairs “Blue Distance” with “Hot Pursuit.” Masonry pairs Zen’s “Persimmon Light” with Sunday Ink’s “Breach Beat.” Fault Lines pairs Zen’s “Between the Fronds” with the Sunday Ink club mix of “Phase Slip.” Switchboard pairs Zen’s “Hollow Stems” with Sunday Ink’s “Crossed Calls.” Freight pairs Zen’s “One Wing Turning” with Sunday Ink’s “Pallet Jack.” Furnace pairs Zen’s “Thumbprint” with Sunday Ink’s “Handle First.” Clockwork pairs Zen’s “The Long Afternoon” with Sunday Ink’s “Escape Velocity.” Sunday Ink’s Time book packages two sample-identical passes in each two-minute loop. Each edition of Time has six original chapter scores, listed in the [timed-book player](art/music/timed/preview.html). Entering a board fades in its score. Pausing, leaving play, losing foreground, or clearing a level fades it out over 90 milliseconds, and returning to the same chapter and edition resumes its musical position during the session. The Music tab in Settings has a shared switch for chapter music.

Each Challenge chapter has independent Zen and Sunday Ink melodies. The six astronomy scores use low clarinet with buzzing plucks and reversed glass, muted horn with rotary organ and acid bass, a fretless bass and chopped-vowel duet over clay percussion in 7/8, harmonized electric guitar, soft house and a four-voice electronic chorale. The experiment scores use fuzz riffs, acid synthesis, sliced breaks, industrial half-time, stereo call-and-response and an alternating-meter synth-punk march. The [chapter player](art/music/insane/preview.html) includes all twelve recordings and their loop joins.

**Haptics:** a light tick on each tap. The prototype already does this where the browser allows it.

**Accessibility:** respect reduced motion, offer all four play speeds for Classic and Challenge, support the whole screen as the tap target, and offer Space, R and Enter on a keyboard. The prototype has all four, though reduced motion only removes the screen shake.

**Text:** goals are one short sentence that states what must be true at the end. No numbers of taps in a goal.



## Achievements

Home and Pause open one collection shared by both editions. Its seven groups contain 30 chapter discoveries, five mechanic discoveries, six star milestones, nine time milestones, ten secret creative discoveries, sixteen completion milestones and six paired-edition milestones. The collection opens as one continuous grid. Each badge names the accomplishment and depicts its action or target in original line art. Zen uses round celadon seals. Sunday Ink uses notched paper tickets with coral spot color. Related badges sit together, alphabetically by award name or numerically by threshold. Badges are read directly in the grid. Each name uses one type style, with partial progress on a separate line beneath it. The page heading includes the number earned out of the total. A single sealed badge shows the number of unrevealed creative discoveries. Chapter and board names use the active edition.

Each board has at most one authored discovery. Chapter openers reward the first clear. Elsewhere the game observes actual interactions, including distinct-board counts and, for two route discoveries, successful runs along both routes. Forecasts and repeated clears cannot supply extra uses. Collection milestones update independently as soon as their conditions are met. Play continues through discoveries. The Cleared card opens the discovery or the updated collection without losing the result.

Star milestones are 10, 60, 180, 360, 1,080 and 1,800 distinct stars. The 15-, 12- and 10-second tiers each count 1, 5 and 20 distinct boards. A book tracks its first cleared and perfected chapter, half of its chapters cleared, all boards cleared and all stars earned. All 600 distinct finishes earn Cleared All 600 Boards. Paired-edition milestones require evidence from both editions for the same boards. Shared legacy saves count toward global progress.

## Technology

**Prototype:** one HTML file, about 1,300 lines of source plus level data, no install. It loads Three.js r160 and two fonts from the web, so it needs a connection to start.

**Proposed for the product:** Flutter for iPhone and Android.

- The game is flat, small and turn-like. It doesn't need a 3D engine.
- Port `rules.js` to pure Dart with no Flutter import. Run the same solver in tests.

**Proof before committing:** one chapter at a steady 60 frames per second on a mid-range Android phone, with less than 50 ms from touch to flip. If it misses either, try a web build in a native shell.

**Levels:** one JSON file with stable ids. Saves refer to ids, never to positions. Levels are found by search, then chosen and edited by a person.

**Data:** progress and settings stay on the device. No account and no tracking in the first release.

## Milestones

Each one ends with a decision to continue, change or stop.

| | Build | Continue if |
|---|---|---|
| **0 · Play it** | Put the prototype on real phones with 5 to 8 casual players | Most say what a tap does after one level without being told, and want another level |
| **1 · Make the tap matter** | Linkage, recovery changes, both-futures test. Rework Flip, Glass and Swivel to six levels each | Every level passes the requirements. Players describe conflicts between mirrors unprompted |
| **2 · Look and sound** | One finished chapter on a phone, in Flutter | Performance proof passes. A screenshot explains the game to someone new |
| **3 · Content** | All chapters kept after milestone 1, hints, progression, saves | Completion and drop-off meet the measures below |
| **4 · Release** | Stores, accessibility pass, device testing | No blocking defects |

**Milestone 0 is the important one.** The draft records no player trials at the time of writing.

### Measures (proposed)

| Measure | Target |
|---|---|
| Players who finish the first chapter in a test | 80% |
| Median tries to clear a level | 1 to 4 |
| Levels where a player quits the session | Under 5% each |
| Players who can say why a tap went wrong | 80% |
| Chapters a player names as a favorite | At least three different ones across the group |

## Out of scope

- Two or more lights
- Flipping single mirrors, dragging or placing parts
- Lives, energy or timers that end a level
- Level editor, daily puzzles and leaderboards, until after release

## Risks

| Risk | What to do |
|---|---|
| The shared tap feels random, not clever | Milestone 0. Watch whether players predict or mash |
| Players miss the shared-mirror mechanic | Linkage and look before more content |
| Timing shuts out casual players | Slow speed, hold, wide windows, rewind |
| Chapters feel like one game with different paint | Cut any chapter that nobody describes differently |
| Generated levels feel alike | Use search for candidates only. Two people choose |

## Open decisions

| | Question | Recommendation |
|---|---|---|
| 1 | Name clearance | Beam Blips is the chosen name. The initial store search found no exact title match. Check trademarks before commissioning art |
| 2 | Which chapters stay | Decide after milestone 0. Trail is the weakest today |
| 3 | Platform | Flutter, subject to the proof |
| 4 | Orientation | Six-column boards keep their vertical camera tracking when an iPad window rotates or resizes. Landscape on iPhone and Android remains open |
| 5 | Price | Paid once, or free first chapter with one unlock. No ads |
| 6 | Stars | Chapter challenges instead of pickups and tap counts |
| 7 | Preview | Keep the current path. Test showing the tapped one as well |
