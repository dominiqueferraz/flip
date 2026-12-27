# Campaign balance and route checks

Both editions share the same 600 boards. The comparison starts at `27488bf`. The revision keeps board IDs. Ordered boards now require every numbered group for a clear. The save migration uses the previous order to retain access to boards a player had already unlocked.

## Returning mechanics

The rebalance changed 104 Classic boards, reassigned 46 Time layouts and rebuilt 27 Challenge boards relative to `f64a263`. All 600 IDs, their order, existing tutorial keys and number of star slots per board stayed the same. Six new lesson keys cover the returning obstacles. Players keep their stars and access to the same named slots, even when the puzzle has changed. The 1,764 recorded wins include 1,442 Classic routes, 120 Time routes and 202 Challenge routes.

### Classic

The [route checks](../test/solution_audit_test.dart) count a board once if it brings back a piece from an earlier chapter and a recorded win encounters one of those pieces. For hazards an encounter can mean crossing a sweeper lane or passing beside a needle. The count excludes linked mirrors, fixed walls, pickups, exits and star targets. A gate paired with a sweeper in Traffic counts as one chapter’s own pieces. A needle paired with a shield in Shield counts as a return.

Chapters | Before | Now | Returning pieces by chapter, out of 20
---|---:|---:|---
2–6 · Glass to Trail | 11/100 | 43/100 | 5, 7, 8, 12, 11
7–12 · Masonry to Clockwork | 13/120 | 81/120 | 12, 13, 13, 13, 15, 15
13–18 · Needles to Stamp | 96/120 | 100/120 | 16, 16, 16, 16, 20, 16

Flip introduces the first pieces. Tint returns in Passing Lane, Pendulum, Aftershock and Lower Bank before the final six chapters. Among other combinations, Twin Ridges pairs a seam with a brick, Priority Mail adds switched walls to a numbered delivery, and Narrow Gauge combines cargo with a swivel, wrapping and a trail. All 90 boards in slots 6–20 of the final six chapters have a returning piece.

### Time and Challenge

The [distribution test](../test/cross_mode_test.dart) replays the recorded fastest Time route and the clean Challenge route on each affected board. Each crosses the gate, sweeper track or beam lane. Each active mechanic occurs once in each five-board section. The counts below apply separately to each book. Both keep their existing glass or pickup arrangements.

Group | Timed gates | Sweepers | Pulsed beams | None of these three
---|---:|---:|---:|---:
1 | 4 | 0 | 0 | 16
2 | 4 | 4 | 0 | 12
3–6, each | 4 | 4 | 4 | 8
Total | 24 | 20 | 16 | 60

The first appearances are 1.5, 2.5 and 3.4 respectively. Earlier pieces get more appearances overall because they remain in rotation longer. No level has more than one of the three. A closed gate can cost time or the clean star. A sweeper or live beam can end a run even if just one moving ball hits it. A separate search tried alternate mirror settings for up to 52 beats and kept up to 48 paths per beat. It found a closed-gate rebound or hazard collision on each of the 120 changed boards.

Each column counts boards out of 20. The [Time search](../test/timed_books_test.dart) checks the 30-beat cutoff again with fixed-block rebounds forbidden. Glass, closed gates and edge rebounds remain available. The [Challenge search](../test/solution_audit_test.dart) counts a handoff as required only when every rebound-free clear needs two balls to use the same mirror at opposite angles. The direct route alone cannot establish that.

Group | Time glass | Time block required for gold | Challenge handoff before | Challenge handoff now
---|---:|---:|---:|---:
1 | 0 | 4 | 0 | 0
2 | 4 | 4 | 1 | 4
3 | 6 | 5 | 2 | 7
4 | 8 | 6 | 3 | 11
5 | 9 | 7 | 4 | 15
6 | 13 | 8 | 20 | 20

Time retains all 40 glass layouts. The opening group gives players room to learn the stopwatch and block rebounds. Glass returns from 2.3 onward. The Challenge handoff lesson remains at 2.15. The first compulsory handoff for a clean finish follows at 2.16. Required pickups still gate 47 boards and the other 73 retain their bonus detours. The direct routes share an exit on 27 boards, up from 14.

## Earlier route revisions

- **Classic.** One Tap now has a route past the pickup. Crystal Tail, Orbital Echo, Outer Ice and Polar Orbit each separate the middle star from par. Across all 357 boards after the opening three, every award is attainable, each pair can be earned separately in at least one direction, and a zero-star clear exists. To avoid false distinctions the audit removes flips that cancel between mirror contacts before comparing awards.
- **Rail Switch** (`gravity-14`). The old five-flip bypass missed both the shaft and the switch. The revised finale requires a passage, an inverted shaft ride and an encounter with a switched wall. All eight award combinations are possible.
- **Time.** The baseline included 125 unreachable linked mirrors, 70 unreachable blocks and 35 unreachable spikes across 105 boards. The revised layouts have none. Bumper, Double Back and Shell Bed used to award three stars for flipping at every contact. No board now awards three Normal stars to that policy or fixed rhythms with periods of 1–12 beats at any phase. The fastest clears still take 26–29 beats, and slower clears remain possible.
- **Challenge.** Cherenkov Ring (`insane-4-9`) used to give four stars for waiting. The clean route now takes one flip and 12 beats. Collecting the bonus requires at least two flips. Turning on beats 19 and 24 finishes with the bonus on beat 28. The saved routes and searches now distinguish par from a rebound-free clear on every board, including End Cap.
- **Challenge finale.** First Layer, Common Readout, Calorimeter and Toroid used to allow clean finishes without a shared mirror handoff. Exhaustive clean searches on all 20 finale boards now require different balls to use the same mirror at opposite angles. Following only one ball or turning at every contact failed on all 20.

## Ordered routes in Classic

The 63 ordered boards include 58 additions to the original five. At 17.5% of Classic, players encounter a sequence roughly once every six levels. Each chapter reserves its first five slots for routes without numbered pickups. The order balances the measured effort below with gaps between sequences and the placement of lessons and finales.

The table uses display slots. The last two columns identify the 19 boards with a sequence-specific first star. The other 44 retain existing challenges, including the paired tint targets. The [Classic fixtures](../test/fixtures/) contain 1,442 winning routes across all 360 levels.

Chapter | Ordered | Tint match | No bounces between numbers | Plain pickups before 1
---|---|---|---|---
flip | 12, 17, 20 | — | 17 | —
glass | 8, 14, 19 | — | 19 | —
color | 12, 15, 20 | 12, 15, 20 | — | —
traffic | 9, 15, 18 | — | 9 | 15
swivel | 7, 14, 20 | — | 7 | —
trail | 7, 13, 18 | — | — | —
masonry | 6, 12, 17 | — | — | 6
fault_lines | 7, 13, 16, 20 | — | 13 | 16
switchboard | 7, 12, 15, 19 | — | — | 7
freight | 9, 13, 19 | — | — | 19
furnace | 8, 12, 16, 20 | — | — | 12
clockwork | 9, 12, 16, 19 | — | — | 19
needles | 10, 13, 16, 20 | 16 | 13 | —
pulse | 8, 13, 17 | 8 | 17 | —
passage | 9, 12, 15, 18 | 15 | 12 | 9
gravity | 9, 12, 16, 19 | 12 | — | 9
shield | 8, 12, 17, 20 | 12 | — | 20
stamp | 8, 11, 15, 19 | 15 | — | 8

On 62 of the 63 boards a recorded par route crosses a number it cannot yet collect and returns for it. Pulse 8 loops through the violet ring and comes back through the bar instead. These replays demonstrate routes players can take. They do not prove that all winning routes follow the same loop.

## Which alternatives remain

On 110 Classic boards a clear omits at least one tracked event. A successful route can avoid danger or give up a star. For example, Express teaches the sweeper lane, and Hidden Hinge explicitly rewards avoiding the tunnel. Going close to a needle and crossing an edge are optional. Those choices remain available. On Trapdoor the one-flip route teaches the tunnel, while a three-flip alternative skips it and earns no stars. On Return Ticket the three-flip route uses the gate. A ten-flip route bypasses it but still has to fill the latch and earns no stars.

No board cleared on the idle probe. Turning at every contact clears 32 Time boards outside the gold window. Following one ball clears 46 Challenge boards in the first five chapters. This probe allows rebounds. Those clears can miss the clean star. A fixed rhythm can sometimes win, especially with rebounds. These probes measure specific shortcuts. They do not establish what a player understands.

## Progression

Each row shows average estimated effort by displayed slot. Compare scores within a book. The four groups rise within every chapter, with individual exceptions for lessons, practice and finales. The chapter means also rise in Time and Challenge. Classic follows the order in which pieces are taught, so the chapter means can fall when the focus changes.

Chapter ID | 1–5 | 6–10 | 11–15 | 16–20 | Mean
---|---:|---:|---:|---:|---:
flip | 19.0 | 26.2 | 29.3 | 52.2 | 31.7
glass | 27.2 | 34.5 | 42.3 | 52.5 | 39.1
color | 27.3 | 38.1 | 45.9 | 57.5 | 42.2
traffic | 21.8 | 33.9 | 38.4 | 50.9 | 36.3
swivel | 22.6 | 30.7 | 35.0 | 44.9 | 33.3
trail | 25.0 | 34.3 | 36.1 | 45.3 | 35.2
masonry | 31.2 | 50.3 | 56.2 | 65.0 | 50.7
fault_lines | 23.3 | 32.2 | 37.2 | 45.3 | 34.5
switchboard | 22.8 | 38.4 | 45.5 | 56.1 | 40.7
freight | 25.4 | 40.1 | 48.2 | 54.5 | 42.0
furnace | 23.6 | 33.1 | 40.0 | 46.0 | 35.7
clockwork | 21.5 | 33.7 | 40.4 | 48.8 | 36.1
needles | 17.8 | 29.6 | 42.2 | 54.9 | 36.2
pulse | 19.0 | 32.8 | 37.7 | 58.5 | 37.0
passage | 14.6 | 28.3 | 41.9 | 55.2 | 35.0
gravity | 22.4 | 34.7 | 51.3 | 58.5 | 41.7
shield | 20.7 | 33.5 | 47.1 | 58.8 | 40.0
stamp | 16.9 | 28.6 | 44.1 | 57.7 | 36.8
timed-stones | 28.4 | 32.6 | 33.4 | 37.6 | 33.0
timed-terrace | 33.6 | 37.6 | 38.8 | 41.5 | 37.9
timed-pond | 37.0 | 38.6 | 39.6 | 42.6 | 39.5
timed-channels | 37.4 | 39.3 | 42.5 | 47.4 | 41.7
timed-crossing | 38.6 | 40.5 | 45.6 | 50.4 | 43.8
timed-daybreak | 44.7 | 49.3 | 50.5 | 52.8 | 49.4
insane-1 | 8.1 | 10.2 | 15.5 | 17.3 | 12.8
insane-2 | 11.6 | 16.3 | 17.0 | 25.0 | 17.5
insane-3 | 11.9 | 18.2 | 24.4 | 30.1 | 21.1
insane-4 | 12.6 | 20.2 | 26.8 | 34.6 | 23.6
insane-5 | 19.6 | 29.7 | 36.8 | 42.7 | 32.2
insane-6 | 40.3 | 45.1 | 50.6 | 55.1 | 47.8

The [scoring tool](../tool/progression.dart) assigns five points per change of linked setting, one third per beat and 0.55 per turn. Time uses the gold route. Challenge uses the recorded route and adds three points for the third ball. Classic takes the cheapest observed route including 0.6 per rebound up to five and 1.5 per distinct tracked event, then adds 0.03 for each failed attempt in 200 seeded trials. Trials choose independently whether to flip at each contact. These weights are design estimates. They have no calibration against human completion rates or timing errors.

## Reproduction

Run from the project root with Flutter dependencies installed and the bundled Dart SDK on PATH.

```sh
dart tool/audit.dart | dart tool/progression.dart
dart tool/audit.dart --replay gravity-14 mask4
dart tool/audit.dart traffic-4
dart tool/candidates.dart
```

The audit emits one JSON record per board in catalog order. Limit it by board or chapter ID. Replay uses the game’s [Run](../lib/rules.dart) simulation. Beat zero follows launch. A flip precedes the next advance. Award masks use bits 1, 2, 4 and so on in display order. The candidate generator defaults to the original Cherenkov Ring layout to reproduce the two alternatives. Pass a board ID to try a current one-flip Challenge layout with one bonus pickup.

The graph branches on both settings at linked contacts, tracking periodic phase, mutable pieces, objectives and event history. It exhausted 294 Classic graphs and all 120 Time graphs. The other 66 Classic boards reached the 50,000-state budget, adjustable via `AUDIT_STATES`. The clean Challenge search exhausted all 120 boards. With rebounds the search is bounded by 50,000 expansions or 100 beats. Recorded solutions can run longer. Missing routes in a bounded search remain uncertain.

The method draws on [Smith, Butler and Popović](https://grail.cs.washington.edu/wp-content/uploads/2015/08/smith2013qop.pdf) for counterexample searches, [Chen](https://media.gdcvault.com/gdcsummer2020/presentations/GDC2020%20Final%20PPT.pdf) for separating obstacle characteristics and access, and [Kristensen, Valdivia and Burelli](https://arxiv.org/pdf/2306.14626) for comparing the stronger end of simulated runs. The last study involved a different game, learned agents and human play data.
