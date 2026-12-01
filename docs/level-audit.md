# Level audit

This table records the supplied prototype solver’s results for the original 24 landscape boards. Random win and loss rates describe those simulated runs. The playable portrait catalog has 240 boards across twelve chapters. The rules tests replay par and challenge solutions for every board and check that each of its three stars can be earned. [Portrait route fixtures](../test/fixtures/level_routes.json)

## First six portrait chapters

The 96 additions have verified pars of two to five taps. Searching the game simulation found no finish with fewer taps on any of these boards. The par routes range from 12 to 80 beats. A player can earn the pickup, time or bounce challenge on a separate run.

| Chapter | Contrast to try |
|---|---|
| Flip | Backstop rewards a bank off a wall. Third Time Around asks for three passes through a latch. |
| Glass | Bookends ends when the second pane breaks. The Last Pane opens a well after five breaks. |
| Color | Violet Pocket uses one tint. Last Wash sends the light through violet and ivory bars. Stained Glass adds a pane to break. |
| Traffic | Missed Beat allows a gate rebound. Sidestep uses a sweeper. Return Ticket puts a two-pass latch on a timed course. |
| Swivel | Ratchet revisits amber mirrors. Trapdoor adds a tunnel. Breakaway also requires breaking a pane. |
| Trail | Side Stitch wraps sideways. Homeward sends a growing trail back to a well near the launch. Cast Off finishes at a deep well after six bits. |

On the 390 × 650 playfield used by the viewport tests, 26 of the first 120 levels have a well below the opening view. The first is Twice Round in Flip. The number varies with the playfield dimensions.

## Expansion chapters

All 120 expansion pars were checked by searching for a win below the authored tap count. The replay fixtures collectively earn all 360 expansion stars. A change of edition keeps the layout, schedule, and star targets. At a playfield size of 390 × 650, another 16 boards start with the well below the opening view, bringing the campaign total to 42.

| Chapter | Par taps | Beats on par routes | Replay fixtures |
|---|---:|---:|---|
| Masonry | 1–6 | 18–67 | [37 routes](../test/fixtures/masonry_routes.json) |
| Fault Lines | 1–4 | 13–50 | [33 routes](../test/fixtures/fault_lines_routes.json) |
| Switchboard | 1–5 | 10–59 | [32 routes](../test/fixtures/switchboard_routes.json) |
| Freight | 1–5 | 12–56 | [38 routes](../test/fixtures/freight_routes.json) |
| Furnace | 1–4 | 14–47 | [37 routes](../test/fixtures/furnace_routes.json) |
| Clockwork | 1–3 | 12–87 | [31 routes](../test/fixtures/clockwork_routes.json) |

## Original landscape prototype

- **Par** is the fewest taps the solver found. **Beats** is how long that run takes. `*` marks a search that hit its state limit, so par is the best found and not proven.
- **Smallest window** is the fewest consecutive beats that work for any one tap in the par run.
- **Taps if separate** is the fewest taps if each mirror flipped on its own. When it equals par, the shared tap is not changing the puzzle.
- **Random** is 300 runs that tap on a quarter of beats for up to 40 beats.

| Level | Title | Mirrors | Amber | Par | Beats | Smallest window | Second star | Taps if separate | Shared tap matters | Random wins | Random losses |
|---|---|---|---|---|---|---|---|---|---|---|---|
| flip-1 | One Tap | 2 | 0 | 1 | 14 | 7 | 1 | 2 | yes | 67% | 0% |
| flip-2 | Corner | 5 | 0 | 1 | 14 | 15 | 4 | 1 | no | 64% | 0% |
| flip-3 | Twice Round | 5 | 0 | 1 | 21 | 3 | 1 | 1 | no | 11% | 0% |
| flip-4 | Detour | 7 | 0 | 2 | 12 | 3 | 4 | 1 | yes | 28% | 0% |
| glass-1 | First Crack | 2 | 0 | 1 | 21 | 8 | 1 (no bounces) | 2 | yes | 34% | 0% |
| glass-2 | Three Panes | 4 | 0 | 3 | 21 | 3 | 3 (no bounces) | 3 | no | 10% | 0% |
| glass-3 | Scatter | 3 | 0 | 3 | 17 | 4 | 3 (no bounces) | 3 | no | 12% | 0% |
| glass-4 | Clear Out | 2 | 0 | 2 | 26 | 3 | 2 (no bounces) | 3 | yes | 2% | 0% |
| color-1 | Tint | 1 | 0 | 1 | 12 | 7 | 1 (no bounces) | 1 | no | 77% | 0% |
| color-2 | Checkpoint | 4 | 0 | 2 | 13 | 2 | 4 | 3 | yes | 33% | 0% |
| color-3 | Two Tints | 5 | 0 | 2 | 15 | 3 | 2 | 2 | no | 25% | 0% |
| color-4 | Sorted | 4 | 0 | 3 | 13 | 3 | 3 (no bounces) | 3 | no | 23% | 0% |
| traffic-1 | Gate | 1 | 0 | 1 | 12 | 7 | 1 (no bounces) | 1 | no | 93% | 0% |
| traffic-2 | Sweeper | 5 | 0 | 2 | 15 | 2 | 4 | 1 | yes | 19% | 45% |
| traffic-3 | Turnstile | 2 | 0 | 2 | 15 | 5 | 2 (no bounces) | 1 | yes | 56% | 0% |
| traffic-4 | Express | 3 | 0 | 1 | 11 | 6 | 1 (no bounces) | 1 | no | 88% | 0% |
| swivel-1 | Second Pass | 2 | 2 | 1 | 16 | 8 | 1 (no bounces) | 2 | yes | 45% | 0% |
| swivel-2 | Give and Take | 3 | 2 | 1 | 12 | 8 | 4 | 2 | yes | 37% | 0% |
| swivel-3 | Tunnel Turn | 3 | 3 | 2 | 25 | 8 | 2 (no bounces) | 1 | yes | 10% | 0% |
| swivel-4 | Pinball | 5 | 3 | 2 | 16 | 4 | 2 | 1 | yes | 36% | 0% |
| trail-1 | Three Bits | 4 | 0 | 1 | 17 | 3 | beat 25 | 1 | no | 67% | 0% |
| trail-2 | Four Bits | 5 | 0 | 2 | 22 | 5 | beat 30 | 1 | yes | 30% | 27% |
| trail-3 | Loose Ends | 4 | 0 | 2 | 19 | 5 | beat 27 | 1 | yes | 42% | 0% |
| trail-4 | Long Tail | 4 | 0 | 2 | 26 | 6 | beat 34 | 1 | yes | 25% | 75% |
