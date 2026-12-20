# Level audit

This is a historical baseline. See the [solution audit](solution-audit.md) for the revised boards and play order.

## Earlier difficulty order

The review covered all 600 boards in the 30 chapters of Classic, Time and Challenge. Both editions use the resulting order. The estimates come from the game simulation at Normal pace.

- **Classic.** Rank the easiest verified clear for each board. The score weights tap count, route length, the tightest tap window, timing sensitivity, rebounds, required pickups and glass, hazards, and other pieces to track. A deep exit adds a visibility cost. Route and par stars remain optional for progression. The review uses the recorded routes, so an undiscovered solution may make a board easier.
- **Time.** The timed layouts were redesigned in the existing book order. Searching both mirror angles at each contact gives a fastest finish of 26–29 beats across the 120 boards. Each has a slower clear between 31 and 44 beats. Opening three-star routes require at least three flips, rising to at least seven in the last two boards of the final chapter. The three-star cutoff is 30 beats at Normal pace. At 2× the ball and board still pass through the same beats, six per second. The same verified routes finish in approximately 4.3–4.8 seconds at 2×, within the cutoff of 5 seconds for the fourth star.
- **Challenge.** Group by the number of flips in the verified clean route. Within a group, weigh tap windows, handoffs between balls, shared mirrors, pickups, and the length of the run. The route tests also check that each clean tap window spans at least three beats and that any combination of taps within those windows leads to the same board state.

In the original ordering audit, Classic and Time tap windows measure how far one tap can move in either direction while the other taps stay fixed. For the timing-sensitivity probe, taps are centered in their windows and shifted independently by up to two beats across 192 seeded runs. Near ties retain the previous order within half-point score bands. Teaching boards appear before routes that rely on them, including the wall and latch lessons in Flip, the sweeper lesson in Traffic, and the hatch and fragile-floor lessons in Passage.

Examples from the audit:

| Book | Board | Previous slot | Revised slot | What the replay showed |
|---|---|---:|---:|---|
| Classic | Express | 4 | 2 | The revised one-flip route crosses the sweeper track and passes the timed gate. |
| Classic | Transit Window | 16 | 5 | The original two-flip route moved it earlier. The revised board takes three taps at par. |
| Classic | Pallet Passage | 8 | 20 | The verified clear takes five flips alongside the cargo and puncture hazards. |
| Challenge | `insane-6-7` | 10 | 6 | It is a gentler five-flip entry before routes with tighter or more numerous handoffs. |

## Campaign star routes

The review starts at the fourth playable board of each book, using display order. Both editions run the same simulation. Of the 357 Classic boards in scope, 325 replace Finish and 32 already have two tint-related targets. The first three keep Finish. The review also covers 117 Time boards and 117 Challenge boards. [Time and Challenge findings](book-mechanics.md) list the individual issues. Those two books are unchanged.

The [Classic fixtures](../test/fixtures/) record 1,275 clears across all 360 boards. Each of the 325 new targets has a zero-star replay, a winning replay that separates it from the middle star and one that separates it from par. The latter two can be the same run. The [tint search](../test/color_routes_test.dart) checks all 32 tint boards separately. Progress depends on clearing, even when no target is met.

**Split routes** counts boards with both a par clear missing the middle star and an above-par clear earning it. A board may also have a solution that earns both. **Reworked** counts changes to routes, pieces or timing, excluding star data and wording. The four middle columns classify the second star.

| Chapter | Reworked | Pickups | Bounces | Edge crossings | Bypass | Split routes |
|---|---:|---:|---:|---:|---:|---:|
| Flip | 0 | 12 | 8 | 0 | 0 | 19 |
| Glass | 0 | 9 | 11 | 0 | 0 | 20 |
| Color | 0 | 20 | 0 | 0 | 0 | 20 |
| Traffic | 3 | 12 | 8 | 0 | 0 | 19 |
| Swivel | 2 | 12 | 7 | 0 | 1 | 19 |
| Trail | 2 | 0 | 0 | 20 | 0 | 17 |
| Masonry | 0 | 20 | 0 | 0 | 0 | 20 |
| Fault Lines | 0 | 20 | 0 | 0 | 0 | 20 |
| Switchboard | 2 | 20 | 0 | 0 | 0 | 20 |
| Freight | 1 | 18 | 2 | 0 | 0 | 20 |
| Furnace | 0 | 14 | 6 | 0 | 0 | 20 |
| Clockwork | 1 | 18 | 2 | 0 | 0 | 20 |
| Needles | 4 | 15 | 4 | 1 | 0 | 17 |
| Pulse | 6 | 15 | 4 | 1 | 0 | 18 |
| Passage | 8 | 14 | 4 | 1 | 1 | 15 |
| Gravity | 13 | 17 | 2 | 1 | 0 | 17 |
| Shield | 6 | 16 | 3 | 1 | 0 | 18 |
| Stamp | 7 | 16 | 2 | 1 | 1 | 19 |
| **Total** | **55** | **268** | **63** | **26** | **3** | **338** |

### What changes a decision

The [mechanic test](../test/route_mechanics_test.dart) tries both linked angles at a contact. It looks for the interaction on every board that uses the mechanic, including returns. The search stops after 100 beats or 15,000 decision states per board. A witness is evidence of reachability. It does not prove the best route, require every individual tile to be used or measure human difficulty. Mandatory break, delivery, latch and pickup objectives are also checked on winning replays. The revised pars are four on Last Delivery (`freight-20`), one on `pulse-12` and four on `pulse-11`. Each fell by one on a verified clear.

| Mechanic | Teaching decision and later use |
|---|---|
| Linked mirrors, latches and glass | On Twice Round, fill the latch without a third pass. Figure Eight combines the same constraint with avoiding rebounds. Glass can reward breaking the last pane before a wall bounce, leaving the exit leg free. |
| Gates and sweepers | Gate gives a turn before the barrier. Express places the track and gate on the pickup lanes. A seven-beat shortcut earns nothing. The fourteen-beat par path passes beside the sweeper. Outer Ice now puts the track across the approach to the fragile section. |
| Swivels and tunnels | Second Pass limits amber hits. On Hidden Hinge, the quick tunnel clear and the outside route earn different stars. Vector Drum adds a fork after the swivel so a return meets the changed angle. |
| Wrapping and trails | Three Bits has separate routes for par, no edge crossings and taking the left pickup first. The tail can catch a wrong turn here and on later boards with clocks, beams and protection. |
| Masonry and seams | Dressed Face rewards two productive strikes. First Tremor has a clear that starts the break and another that returns across the released tiles. Later courses combine the same pieces with hazards or cargo lanes. |
| Switches and freight | Throw the Switch rewards one swap. Other boards reward banking off a solid striped wall. First Shipment rewards parking with the push as the only rebound. Multi-load boards give a larger allowance that includes the final push. |
| Vents and clocks | Cooling Beat lets the player choose the last safe beat. Tick has a linked turn before the clock. Later boards reward both diagonals or a single visit while carrying a trail or dodging a beam. |
| Punctures and beams | First Splinter has a risky return to reach every linked mirror. First Signal has a warning crossing and a separate pickup loop. In mixed boards the player can actually hit a tip or a live beam. |
| Passages and fragile floors | First Hatch gives a choice before entry. First Ice rewards using every fragile tile. Snow Trail lets the player bypass the transfer while avoiding a return to the broken floor. |
| Gravity and protection | Polarity lets the player approach the shaft in either state. Double Inversion uses the upper ring on the return. Rescue Capsule puts the shield on a selected lane. Timing Wheel can now punish taking an exposed lane without it. |
| Timed turns | First Thrust has distinct par, pickup and active-plus-quiet routes. A fourth clear earns no stars. Later boards combine timed turns with the clock, switched walls, wrap or tint. |

## Color and Spot Color

The [Color route tests](../test/color_routes_test.dart) cover the original 20 boards and two boards in each of the last six Classic chapters. Every launch reaches a linked mirror before any tint ring. Both turns lead to a board piece. The tests explore both orientations at every mirror contact, including rebounds, and track the beat cycle, swivels, shafts, shields and spent floors. They record each actual tint change and bar crossing. On every board the player can try the violet bar before taking the first ring. Every clear uses every ring and bar. The wrong tint can reach each bar and pass over each pickup without collecting it. The search checks the minimum tap count and confirms that a clear can miss every award. In the original chapter a backward search from the wells verifies that every reachable position still has a way out. The [57 original chapter replays](../test/fixtures/level_routes.json) and 27 later replays cover all 96 stars.

In the original chapter, fourteen boards award stars for staying within a bounce limit, collecting every pickup and meeting par. Ivory Landing, Sorted, Two Coats, Prism, Overprint and Indigo Drop award the complete ivory set, the complete violet set and par. A pickup only checks the current tint. Each set must be collected in one clear, but players can earn the two sets on different runs.

| Board | Route choice |
|---|---|
| 3.2 Checkpoint | Two taps take violet through the lower bar. A third turns onto the right lane for both violet diamonds without bouncing. |
| 3.3 Two Tints | Take the upper dot before turning violet. Switch back to ivory on the right for the lower dot on the left. |
| 3.5 Ink Trap | Two taps hit par. Three take every diamond. Four avoid every bounce. |
| 3.10 Sorted | Three taps pass both bars. Two different five-tap routes take the ivory dots or the violet diamonds. |
| 3.15 Violet Fringe | Break the pane and return to the eight-pickup ring in violet to complete both halves. |
| 3.16 Prism | The upper fork splits the violet ring and diamonds. Break the pane above the right turn and return for the diamonds before switching to ivory. |
| 3.20 Indigo Drop | Break the pane and alternate violet, ivory and violet. Six taps reach the well. Eight collect both sets along the way. |

Of the twelve later boards, nine pair a bounce limit with the pickup star. Violet Seam, Transit Window and Violet Lift give each tint a separate star. Nine of the twelve require switching back to ivory.

| Board | Route choice |
|---|---|
| 13.9 Mineral Index | Turn past the crystal tips for violet. Double back for the two diamonds before the swivel. |
| 13.12 Violet Seam | The upper diamond and lower dot need opposite tints. Three taps reach the well without either. |
| 14.4 Spectrum Scan | Cross the beam on both sides. The three-tap route passes the diamond in ivory. |
| 14.5 Transit Window | Take the ivory dot first or return through the beam in violet for the lower diamond. |
| 15.13 Airlock Return | The glass rebound opens a return to the diamonds. Save the fragile floor for the ivory circuit. |
| 15.15 Violet Ice | Choose which bridge to spend first. Only one direction brings violet to the diamond on the way back. |
| 16.8 Violet Lift | Reverse the shaft from below. Return to the upper dot after changing back to ivory. |
| 16.9 Rotary Shaft | Pass the violet bar, ride the shaft down, reverse it and approach the swivel from below. |
| 17.13 Rescue Spindle | Route the shield and violet ring in either order before the puncture. Only one order collects the diamond at two bounces. |
| 17.14 Violet Capsule | The shield sits beyond the diamond. Turn violet before taking the shield for the pickup star. |
| 18.7 Violet Vector | A trip for the pair of diamonds can replace the wait for the nozzle. |
| 18.16 Vector Drum | Cross the beam in violet and catch the downward nozzle. Five taps take the diamond before the swivel. |

## Replay examples

| Board | What the replay checks |
|---|---|
| Figure Eight (flip-9) | Both short routes fill the latch twice. The two-tap par route uses a rebound and finishes on beat 29. Four taps avoid rebounds and finish on beat 22. |
| Three Bits (trail-1) | The one-tap route wraps. Two taps keep the trail inside the edges and collect the same three bits. Both finish on beat 17. |
| Hidden Hinge (swivel-10) | The tunnel route reaches the well in two taps. Three taps bypass both mouths. |
| Passage 5 | One tap takes the inlet to the exit on beat 6. Three taps turn onto the outside lane, cross the single-use floor and collect both pickups on beat 12. |
| Brush Trail / Snow Trail (paper-10) | One tap takes the inlet on a 13-beat clear. The three-tap bypass takes 27 beats. A four-tap clear leaves the fragile floor before a bounce but misses the other two targets. |
| Shield 19 | The light first crosses the spare coat while protected. After a puncture it opens the switchboard gate and doubles back to collect that coat for the final crossing. The four-tap route finishes on beat 22. |

## Historical portrait campaign difficulty

This earlier audit covers the first 240 Classic courses and records their order at the time. Grades estimate the difficulty of earning Finish. The two optional challenge stars can be earned on later runs.

- **A** Introductory
- **B** Practice
- **C** Intermediate
- **D** Advanced
- **E** Expert

Each grade combines par taps, route length, the tightest tap window, timing sensitivity, restart risk, and the amount of board state the player has to track. Board state includes required pickups, glass, latch passes and chapter components. A well below the opening viewport at 390 × 650 adds a visibility cost. The grade cutoffs on the weighted scale are 8, 12, 16 and 20. The sequence follows the grades within each chapter, with some same-grade moves to teach one mechanic at a time and a few easier boards between challenges.

The measurements and board order below predate the Color redesign. See [Color and Spot Color](#color-and-spot-color) for the current routes.

The recorded par route for a board is the most forgiving by the weighted measure when more than one is available. **Window** is the smallest continuous number of whole beats over which any one tap can be moved while the others stay fixed, still finishing within four extra beats with the same tap count. **Offset clear** is the finish rate across 128 seeded runs shifting each tap independently by up to two beats, allowing 16 extra beats. **Exploration restart** is the collision rate across 240 runs that try a flip at each linked-mirror contact with 35% probability, stopping after 80 beats or three taps over par. These are simulator probes. Route fixtures can underrepresent easier Finish routes, and the probes do not measure player clear rates or assisted timing in the opening tutorial.

Across the first five slots of each chapter, intermediate-or-harder boards fall from 14 to 6, and boards with a tap window under three beats fall from 8 to 3. Advanced or expert boards appear only after those five slots. A few chapters still have a sizable step after their opener because the existing catalog has just one introductory board.

| Chapter | Previous first five | Revised first five | What changed |
|---|---|---|---|
| Flip | A A B B B | A A A B B | Kickback teaches wall rebounds with a five-beat tap window. Twice Round teaches latches at slot 7. |
| Glass | A C C C C | A B C C C | Crosscut and Bookends give two-tap practice before the first three-tap board. Deep Cut closes the chapter. |
| Color | A B B C C | A B B B B | Tint, Checkpoint and Two Tints establish the color barriers before deeper boards and combinations with glass. Indigo Drop closes with five taps. |
| Traffic | A C B A B | A B B A B | Gate and Turnstile introduce gates. Blind Corner introduces sweepers at slot 3. Sweeper moves from slot 2 to 8, and the latch combination Return Ticket closes the chapter. |
| Swivel | A A C B B | A A A B B | Two one-tap boards teach swivels. Trapdoor introduces tunnels at slot 3 with a five-beat window. Tunnel Turn has a one-beat window and moves to slot 17. |
| Trail | A C B C B | A B B B B | Side Stitch and Loose Ends follow Three Bits. Four Bits moves from slot 2 to 11, and the restart-heavy Long Tail moves from slot 4 to 14. |
| Masonry | A A C C B | A A B C C | The first five boards use one brick. The four-brick Courtyard moves from slot 10 to 19, before Keystone. |
| Fault Lines | A B B A A | A A A B B | Six single-seam boards precede Double Tremor. The four-tap Split Island moves to the finale. |
| Switchboard | A A B B A | A A A B B | Two one-tap boards and three two-tap boards establish a single switch before Relay Pair introduces two switches. |
| Freight | A B A B B | A A B B B | Broadside practices one sideways push before Second Shove. Five single-crate boards precede Opposing Berths. |
| Furnace | A A C C B | A A B B C | Three single-vent boards lead into Three in Line, whose sampled timing offsets all finish. Counterphase moves from slot 6 to 17. |
| Clockwork | A A A A B | A A A A B | One-dial boards lead into In Step. Paired and matched mechanics build toward the longer Clock Tower. |

### Flip

| Slot | Board ID | Title | Grade | Par taps | Beats | Window | Offset clear | Exploration restart |
|---:|---|---|:---:|---:|---:|---:|---:|---:|
| 1 | flip-1 | One Tap | A | 1 | 17 | 8 | 59% | 0% |
| 2 | flip-2 | Corner | A | 1 | 14 | 10 | 100% | 0% |
| 3 | flip-12 | Kickback | A | 2 | 19 | 5 | 100% | 0% |
| 4 | flip-16 | Short Hop | B | 2 | 17 | 3 | 46% | 0% |
| 5 | flip-4 | Detour | B | 2 | 12 | 3 | 34% | 0% |
| 6 | flip-5 | Elbow Room | B | 2 | 14 | 2 | 38% | 0% |
| 7 | flip-3 | Twice Round | B | 1 | 29 | 5 | 61% | 0% |
| 8 | flip-9 | Figure Eight | B | 2 | 29 | 5 | 100% | 0% |
| 9 | flip-8 | The Long Way In | B | 2 | 25 | 2 | 50% | 0% |
| 10 | flip-19 | Hairpin | B | 3 | 12 | 3 | 39% | 0% |
| 11 | flip-13 | Side Pocket | B | 2 | 22 | 2 | 37% | 0% |
| 12 | flip-6 | Up and Over | B | 2 | 25 | 2 | 80% | 0% |
| 13 | flip-7 | Backstop | B | 3 | 17 | 3 | 34% | 0% |
| 14 | flip-15 | Downstairs | C | 2 | 20 | 2 | 32% | 0% |
| 15 | flip-10 | Pocket Change | C | 3 | 17 | 2 | 22% | 0% |
| 16 | flip-11 | Lower Loop | D | 4 | 26 | 2 | 19% | 0% |
| 17 | flip-17 | Third Time Around | D | 3 | 32 | 2 | 11% | 0% |
| 18 | flip-18 | Switchback | D | 3 | 35 | 2 | 21% | 0% |
| 19 | flip-14 | Buttonhook | D | 4 | 33 | 2 | 14% | 0% |
| 20 | flip-20 | The Long Descent | E | 5 | 42 | 2 | 18% | 0% |

### Glass

| Slot | Board ID | Title | Grade | Par taps | Beats | Window | Offset clear | Exploration restart |
|---:|---|---|:---:|---:|---:|---:|---:|---:|
| 1 | glass-1 | First Crack | A | 1 | 21 | 9 | 62% | 0% |
| 2 | glass-17 | Crosscut | B | 2 | 19 | 3 | 59% | 0% |
| 3 | glass-5 | Bookends | C | 2 | 20 | 2 | 24% | 0% |
| 4 | glass-14 | Double Glazing | C | 3 | 24 | 3 | 61% | 0% |
| 5 | glass-6 | Falling Shards | C | 2 | 43 | 3 | 64% | 0% |
| 6 | glass-10 | Skylight | C | 3 | 18 | 2 | 41% | 0% |
| 7 | glass-3 | Scatter | C | 3 | 17 | 4 | 16% | 0% |
| 8 | glass-2 | Three Panes | C | 3 | 21 | 3 | 22% | 0% |
| 9 | glass-16 | Three Windows | C | 3 | 26 | 3 | 39% | 0% |
| 10 | glass-4 | Clear Out | C | 2 | 30 | 3 | 34% | 0% |
| 11 | glass-9 | Aftershock | C | 3 | 37 | 3 | 62% | 0% |
| 12 | glass-8 | Four Corners | C | 2 | 55 | 3 | 66% | 0% |
| 13 | glass-12 | Keyhole | C | 3 | 25 | 2 | 16% | 0% |
| 14 | glass-19 | Glassworks | D | 3 | 40 | 3 | 43% | 0% |
| 15 | glass-11 | Fault Line | D | 4 | 28 | 3 | 46% | 0% |
| 16 | glass-7 | Catch Basin | D | 3 | 48 | 2 | 42% | 0% |
| 17 | glass-15 | Splinters | D | 4 | 41 | 2 | 12% | 0% |
| 18 | glass-20 | The Last Pane | D | 3 | 80 | 3 | 82% | 0% |
| 19 | glass-13 | Quarry | E | 4 | 50 | 2 | 14% | 0% |
| 20 | glass-18 | Deep Cut | E | 3 | 73 | 2 | 42% | 0% |

### Color

| Slot | Board ID | Title | Grade | Par taps | Beats | Window | Offset clear | Exploration restart |
|---:|---|---|:---:|---:|---:|---:|---:|---:|
| 1 | color-1 | Tint | A | 1 | 12 | 8 | 68% | 0% |
| 2 | color-2 | Checkpoint | B | 2 | 13 | 3 | 38% | 0% |
| 3 | color-3 | Two Tints | B | 2 | 15 | 3 | 39% | 0% |
| 4 | color-9 | Ink Trap | B | 2 | 16 | 2 | 40% | 0% |
| 5 | color-16 | Bleach Run | B | 2 | 22 | 3 | 55% | 0% |
| 6 | color-13 | Stained Glass | B | 2 | 25 | 4 | 84% | 0% |
| 7 | color-12 | Undertone | B | 2 | 18 | 2 | 38% | 0% |
| 8 | color-8 | Rinse Cycle | B | 2 | 24 | 3 | 55% | 0% |
| 9 | color-4 | Sorted | C | 3 | 19 | 3 | 40% | 0% |
| 10 | color-6 | Ivory Landing | C | 2 | 16 | 2 | 37% | 0% |
| 11 | color-5 | Violet Pocket | C | 2 | 23 | 2 | 28% | 0% |
| 12 | color-14 | Diptych | C | 3 | 22 | 2 | 49% | 0% |
| 13 | color-15 | Violet Ladder | C | 3 | 20 | 3 | 29% | 0% |
| 14 | color-10 | Two Coats | C | 3 | 19 | 2 | 27% | 0% |
| 15 | color-19 | Violet Fringe | C | 3 | 25 | 2 | 29% | 0% |
| 16 | color-17 | Prism | C | 2 | 36 | 2 | 20% | 0% |
| 17 | color-7 | Overprint | C | 4 | 19 | 2 | 31% | 0% |
| 18 | color-18 | Color Wheel | C | 4 | 27 | 3 | 52% | 0% |
| 19 | color-20 | Last Wash | D | 4 | 27 | 2 | 20% | 0% |
| 20 | color-11 | Indigo Drop | D | 5 | 21 | 2 | 15% | 0% |

### Traffic

| Slot | Board ID | Title | Grade | Par taps | Beats | Window | Offset clear | Exploration restart |
|---:|---|---|:---:|---:|---:|---:|---:|---:|
| 1 | traffic-1 | Gate | A | 1 | 12 | 8 | 59% | 0% |
| 2 | traffic-3 | Turnstile | B | 2 | 19 | 5 | 60% | 0% |
| 3 | traffic-10 | Blind Corner | B | 2 | 18 | 3 | 63% | 13% |
| 4 | traffic-4 | Express | A | 1 | 11 | 6 | 62% | 0% |
| 5 | traffic-7 | Sidestep | B | 2 | 28 | 5 | 100% | 37% |
| 6 | traffic-5 | Missed Beat | B | 2 | 25 | 3 | 44% | 0% |
| 7 | traffic-14 | Roundabout | C | 2 | 35 | 3 | 56% | 27% |
| 8 | traffic-2 | Sweeper | C | 2 | 15 | 2 | 25% | 59% |
| 9 | traffic-8 | Flag Stop | C | 2 | 27 | 2 | 79% | 19% |
| 10 | traffic-17 | Rush Hour | C | 2 | 42 | 3 | 62% | 34% |
| 11 | traffic-6 | Night Crossing | C | 2 | 32 | 4 | 80% | 52% |
| 12 | traffic-12 | Layover | C | 3 | 23 | 2 | 36% | 0% |
| 13 | traffic-16 | Relay | C | 3 | 30 | 2 | 43% | 0% |
| 14 | traffic-9 | Green Wave | C | 3 | 33 | 3 | 36% | 0% |
| 15 | traffic-18 | Late Train | D | 3 | 24 | 3 | 43% | 34% |
| 16 | traffic-11 | Passing Lane | D | 2 | 42 | 2 | 30% | 42% |
| 17 | traffic-19 | Roadside Stand | D | 2 | 49 | 2 | 17% | 49% |
| 18 | traffic-13 | Junction | E | 3 | 41 | 2 | 12% | 34% |
| 19 | traffic-20 | Last Connection | E | 5 | 33 | 2 | 8% | 51% |
| 20 | traffic-15 | Return Ticket | E | 4 | 65 | 2 | 4% | 41% |

### Swivel

| Slot | Board ID | Title | Grade | Par taps | Beats | Window | Offset clear | Exploration restart |
|---:|---|---|:---:|---:|---:|---:|---:|---:|
| 1 | swivel-1 | Second Pass | A | 1 | 16 | 9 | 70% | 0% |
| 2 | swivel-2 | Give and Take | A | 1 | 12 | 9 | 60% | 0% |
| 3 | swivel-7 | Trapdoor | A | 2 | 22 | 5 | 100% | 0% |
| 4 | swivel-15 | Long Lever | B | 2 | 29 | 5 | 100% | 0% |
| 5 | swivel-10 | Hidden Hinge | B | 2 | 12 | 3 | 91% | 0% |
| 6 | swivel-19 | Winding Key | B | 2 | 24 | 3 | 81% | 0% |
| 7 | swivel-5 | Ratchet | B | 2 | 23 | 4 | 79% | 0% |
| 8 | swivel-17 | Combination Lock | B | 2 | 31 | 4 | 100% | 0% |
| 9 | swivel-4 | Pinball | B | 2 | 16 | 4 | 38% | 0% |
| 10 | swivel-6 | Tumbler | B | 2 | 27 | 5 | 100% | 0% |
| 11 | swivel-13 | Burrow | B | 2 | 32 | 5 | 100% | 0% |
| 12 | swivel-16 | Counterturn | B | 2 | 40 | 4 | 100% | 0% |
| 13 | swivel-12 | Rebound | B | 2 | 34 | 3 | 95% | 0% |
| 14 | swivel-11 | Double Click | B | 2 | 26 | 5 | 100% | 0% |
| 15 | swivel-20 | Breakaway | C | 3 | 24 | 4 | 100% | 0% |
| 16 | swivel-18 | Down the Hatch | C | 2 | 52 | 5 | 100% | 0% |
| 17 | swivel-3 | Tunnel Turn | C | 2 | 34 | 1 | 55% | 0% |
| 18 | swivel-9 | Clockwork | C | 3 | 23 | 2 | 36% | 0% |
| 19 | swivel-14 | Escapement | C | 3 | 25 | 2 | 21% | 0% |
| 20 | swivel-8 | Pendulum | D | 3 | 60 | 3 | 59% | 0% |

### Trail

| Slot | Board ID | Title | Grade | Par taps | Beats | Window | Offset clear | Exploration restart |
|---:|---|---|:---:|---:|---:|---:|---:|---:|
| 1 | trail-1 | Three Bits | A | 1 | 17 | 3 | 67% | 0% |
| 2 | trail-5 | Side Stitch | B | 2 | 19 | 4 | 80% | 0% |
| 3 | trail-3 | Loose Ends | B | 2 | 23 | 7 | 47% | 0% |
| 4 | trail-13 | Running Stitch | B | 2 | 29 | 5 | 100% | 3% |
| 5 | trail-17 | Over and Under | B | 2 | 32 | 4 | 83% | 8% |
| 6 | trail-18 | Frayed Ends | B | 2 | 27 | 4 | 69% | 10% |
| 7 | trail-8 | Loose Thread | B | 2 | 17 | 5 | 100% | 73% |
| 8 | trail-10 | Spool | B | 2 | 23 | 4 | 81% | 43% |
| 9 | trail-6 | Hemline | C | 2 | 30 | 2 | 78% | 19% |
| 10 | trail-12 | Updraft | C | 2 | 37 | 3 | 54% | 0% |
| 11 | trail-2 | Four Bits | C | 2 | 22 | 2 | 68% | 35% |
| 12 | trail-9 | Border Run | C | 2 | 29 | 3 | 77% | 26% |
| 13 | trail-15 | Foldover | C | 2 | 38 | 2 | 41% | 0% |
| 14 | trail-4 | Long Tail | C | 2 | 26 | 6 | 40% | 85% |
| 15 | trail-14 | Slalom | C | 3 | 28 | 2 | 50% | 60% |
| 16 | trail-19 | Selvedge | D | 2 | 35 | 2 | 38% | 57% |
| 17 | trail-7 | Home Stretch | D | 3 | 30 | 2 | 25% | 39% |
| 18 | trail-11 | Needle's Eye | D | 3 | 41 | 2 | 26% | 68% |
| 19 | trail-16 | Homeward | E | 3 | 63 | 2 | 23% | 54% |
| 20 | trail-20 | Cast Off | E | 4 | 55 | 2 | 24% | 90% |

### Masonry

| Slot | Board ID | Title | Grade | Par taps | Beats | Window | Offset clear | Exploration restart |
|---:|---|---|:---:|---:|---:|---:|---:|---:|
| 1 | masonry-1 | Cross Grain / First Frost | A | 1 | 22 | 3 | 72% | 0% |
| 2 | masonry-2 | Dressed Face / Thin Skin | A | 1 | 18 | 5 | 100% | 0% |
| 3 | masonry-5 | Mason’s Pocket / Last on the Branch | B | 2 | 31 | 3 | 55% | 0% |
| 4 | masonry-4 | Breach / Under the Bough | C | 2 | 28 | 3 | 30% | 0% |
| 5 | masonry-3 | Blind Face / High Bough | C | 2 | 29 | 2 | 22% | 0% |
| 6 | masonry-7 | Cornerstones / Outer Branches | D | 3 | 34 | 3 | 22% | 0% |
| 7 | masonry-6 | Mortar Course / Two on a Bough | D | 3 | 31 | 2 | 27% | 0% |
| 8 | masonry-9 | Through Wall / Low Branch | D | 3 | 45 | 3 | 27% | 0% |
| 9 | masonry-12 | Two Bays / Fruit and Frost | D | 4 | 38 | 3 | 41% | 0% |
| 10 | masonry-8 | Flying Buttress / Close Cluster | D | 3 | 53 | 3 | 30% | 0% |
| 11 | masonry-15 | Holding Wall / Late Harvest | D | 4 | 50 | 3 | 59% | 0% |
| 12 | masonry-13 | Glass Face / Frozen Pane | D | 4 | 41 | 2 | 9% | 0% |
| 13 | masonry-11 | Undercut / Snow Line | D | 4 | 35 | 2 | 6% | 0% |
| 14 | masonry-14 | Far Corner / Hanging Pair | E | 4 | 45 | 2 | 11% | 0% |
| 15 | masonry-17 | Hidden Pockets / Wide Branches | E | 5 | 51 | 2 | 27% | 0% |
| 16 | masonry-16 | Reverse Order / Second Picking | E | 5 | 48 | 2 | 11% | 0% |
| 17 | masonry-19 | Short Course / At Arm’s Reach | E | 5 | 50 | 2 | 13% | 0% |
| 18 | masonry-18 | Basement / Ground Frost | E | 5 | 48 | 2 | 7% | 0% |
| 19 | masonry-10 | Courtyard / Four Persimmons | E | 4 | 67 | 2 | 9% | 0% |
| 20 | masonry-20 | Keystone / Winter Orchard | E | 6 | 61 | 2 | 4% | 0% |

### Fault Lines

| Slot | Board ID | Title | Grade | Par taps | Beats | Window | Offset clear | Exploration restart |
|---:|---|---|:---:|---:|---:|---:|---:|---:|
| 1 | fault_lines-1 | First Tremor / Curled Tip | A | 1 | 13 | 5 | 100% | 0% |
| 2 | fault_lines-4 | Cross Section / Incoming Water | A | 2 | 18 | 5 | 100% | 0% |
| 3 | fault_lines-5 | Prospector / Quiet Pool | A | 2 | 16 | 4 | 100% | 0% |
| 4 | fault_lines-12 | Long Circuit / Long Strand | B | 2 | 27 | 5 | 100% | 0% |
| 5 | fault_lines-3 | Kink Band / Bent Frond | B | 2 | 14 | 3 | 59% | 0% |
| 6 | fault_lines-13 | Glazier / Sea Glass | B | 2 | 28 | 5 | 100% | 0% |
| 7 | fault_lines-7 | Double Tremor / Two Strands | B | 2 | 19 | 3 | 67% | 0% |
| 8 | fault_lines-18 | Buried Strata / Submerged Garden | B | 2 | 39 | 7 | 100% | 0% |
| 9 | fault_lines-19 | Fast Fault / High Water Mark | B | 2 | 43 | 9 | 100% | 0% |
| 10 | fault_lines-16 | Before and After / Returning Tide | B | 2 | 30 | 4 | 80% | 0% |
| 11 | fault_lines-11 | Deep Shaft / Downshore | B | 2 | 34 | 4 | 100% | 0% |
| 12 | fault_lines-9 | Hairline Fracture / Winding Frond | B | 3 | 16 | 3 | 52% | 0% |
| 13 | fault_lines-15 | Last Rebound / Folded Blade | B | 2 | 30 | 3 | 52% | 0% |
| 14 | fault_lines-17 | Twin Ridges / Twin Fronds | B | 2 | 34 | 3 | 65% | 0% |
| 15 | fault_lines-2 | Slipstream / Ribbon Kelp | B | 2 | 15 | 2 | 16% | 0% |
| 16 | fault_lines-6 | Lower Chamber / Deep Channel | B | 2 | 20 | 2 | 54% | 0% |
| 17 | fault_lines-14 | Far Field / Far Shoal | C | 2 | 42 | 2 | 28% | 0% |
| 18 | fault_lines-8 | Upthrust / Underside | C | 3 | 25 | 2 | 9% | 0% |
| 19 | fault_lines-20 | Aftershock / Turn of the Tide | C | 3 | 50 | 3 | 50% | 0% |
| 20 | fault_lines-10 | Split Island / Island Pools | D | 4 | 35 | 2 | 12% | 0% |

### Switchboard

| Slot | Board ID | Title | Grade | Par taps | Beats | Window | Offset clear | Exploration restart |
|---:|---|---|:---:|---:|---:|---:|---:|---:|
| 1 | switchboard-1 | Throw the Switch / First Ripple | A | 1 | 10 | 5 | 100% | 0% |
| 2 | switchboard-2 | Behind You / After the Rain | A | 1 | 15 | 5 | 100% | 0% |
| 3 | switchboard-5 | Spare Change / Leaf Drip | A | 2 | 15 | 4 | 100% | 0% |
| 4 | switchboard-4 | Side Door / Gap in the Grove | B | 2 | 15 | 3 | 79% | 0% |
| 5 | switchboard-3 | Out and Back / Ripple Again | B | 2 | 28 | 5 | 100% | 0% |
| 6 | switchboard-7 | Relay Pair / Two Pools | B | 2 | 30 | 8 | 100% | 0% |
| 7 | switchboard-11 | Downline / Deep Rain | B | 2 | 26 | 6 | 100% | 0% |
| 8 | switchboard-16 | Contact Pair / Ripples Meet | B | 3 | 27 | 4 | 100% | 0% |
| 9 | switchboard-9 | Backboard / Firm Stem | B | 3 | 24 | 3 | 70% | 0% |
| 10 | switchboard-8 | Bypass / Rain Path | B | 3 | 25 | 4 | 62% | 0% |
| 11 | switchboard-13 | Fuse Glass / Clear Droplet | C | 3 | 33 | 4 | 81% | 0% |
| 12 | switchboard-10 | Crossover / Canopy | C | 3 | 43 | 4 | 79% | 0% |
| 13 | switchboard-19 | Economy Run / Echoing Drops | C | 3 | 47 | 4 | 86% | 0% |
| 14 | switchboard-6 | Passing Siding / Along the Bank | C | 3 | 31 | 3 | 27% | 0% |
| 15 | switchboard-14 | Double Throw / Two Raindrops | C | 3 | 38 | 2 | 55% | 0% |
| 16 | switchboard-12 | Two Stations / Rainwater | D | 3 | 30 | 2 | 6% | 0% |
| 17 | switchboard-17 | Split Circuit / Above the Grove | D | 3 | 39 | 2 | 17% | 0% |
| 18 | switchboard-18 | Lift Shaft / Rainfall | D | 4 | 50 | 3 | 38% | 0% |
| 19 | switchboard-15 | Make and Break / Under the Leaves | D | 4 | 44 | 2 | 22% | 0% |
| 20 | switchboard-20 | Changeover / Through the Thicket | E | 5 | 59 | 2 | 33% | 0% |

### Freight

| Slot | Board ID | Title | Grade | Par taps | Beats | Window | Offset clear | Exploration restart |
|---:|---|---|:---:|---:|---:|---:|---:|---:|
| 1 | freight-1 | First Shipment / First Samara | A | 1 | 12 | 5 | 100% | 0% |
| 2 | freight-3 | Broadside / Crosswind | A | 2 | 14 | 5 | 100% | 0% |
| 3 | freight-2 | Second Shove / Little Gusts | B | 1 | 35 | 3 | 62% | 0% |
| 4 | freight-5 | Bumper / Caught in a Fork | B | 2 | 21 | 3 | 50% | 0% |
| 5 | freight-4 | Dogleg / Drifting Leaf | B | 2 | 28 | 3 | 53% | 0% |
| 6 | freight-7 | Opposing Berths / Facing Leaves | B | 2 | 25 | 3 | 65% | 0% |
| 7 | freight-9 | Staging Area / Leaf Litter | B | 2 | 28 | 3 | 66% | 0% |
| 8 | freight-12 | Hoist / Upward Gust | B | 2 | 36 | 4 | 83% | 0% |
| 9 | freight-14 | Wheel Chock / Shelter | C | 2 | 31 | 3 | 44% | 0% |
| 10 | freight-8 | Transfer Station / Downwind | C | 3 | 37 | 5 | 74% | 0% |
| 11 | freight-11 | Down Freight / Low Ground | C | 2 | 37 | 2 | 22% | 0% |
| 12 | freight-10 | Loading Bay / Windfall | D | 3 | 42 | 3 | 28% | 0% |
| 13 | freight-13 | Break Bulk / Brittle Leaf | D | 3 | 47 | 3 | 34% | 0% |
| 14 | freight-16 | Narrow Gauge / Between Twigs | D | 3 | 37 | 2 | 16% | 0% |
| 15 | freight-19 | Priority Mail / Far Apart | D | 4 | 39 | 3 | 37% | 0% |
| 16 | freight-17 | Lost Parcels / Scattered Seeds | D | 4 | 43 | 3 | 48% | 0% |
| 17 | freight-6 | Overshoot / Blown Past | D | 3 | 48 | 2 | 20% | 0% |
| 18 | freight-18 | Split Shipment / High and Low | D | 3 | 41 | 2 | 16% | 0% |
| 19 | freight-15 | Borrowed Berth / Lifted Again | D | 4 | 35 | 2 | 8% | 0% |
| 20 | freight-20 | Last Delivery / Autumn Floor | E | 5 | 56 | 3 | 31% | 0% |

### Furnace

| Slot | Board ID | Title | Grade | Par taps | Beats | Window | Offset clear | Exploration restart |
|---:|---|---|:---:|---:|---:|---:|---:|---:|
| 1 | furnace-1 | Cooling Beat / First Bud | A | 1 | 14 | 4 | 80% | 20% |
| 2 | furnace-2 | Time Around / Evening Walk | A | 1 | 21 | 11 | 100% | 43% |
| 3 | furnace-5 | Cooling Pocket / Petal and Dew | B | 2 | 20 | 5 | 100% | 44% |
| 4 | furnace-10 | Three in Line / Three Poppies | B | 2 | 35 | 5 | 100% | 38% |
| 5 | furnace-7 | Banked Beat / Brush the Edge | C | 2 | 33 | 3 | 56% | 20% |
| 6 | furnace-4 | Same Pulse / Paired Blooms | C | 2 | 26 | 3 | 45% | 26% |
| 7 | furnace-14 | Timed Passage / Garden Gate | C | 2 | 30 | 3 | 59% | 26% |
| 8 | furnace-12 | Against the Pulse / Uphill | C | 2 | 34 | 2 | 82% | 30% |
| 9 | furnace-8 | Cross and Return / Twice in Passing | C | 3 | 47 | 7 | 100% | 10% |
| 10 | furnace-13 | Recoil / Petal Glass | C | 3 | 34 | 5 | 100% | 75% |
| 11 | furnace-9 | Narrow Interval / Close Buds | C | 3 | 23 | 3 | 59% | 79% |
| 12 | furnace-11 | Falling Pulse / Evening Slope | C | 2 | 24 | 3 | 35% | 15% |
| 13 | furnace-15 | Breathing Space / Petal Lane | C | 4 | 30 | 4 | 100% | 79% |
| 14 | furnace-3 | Two Approaches / Beside the Path | C | 3 | 23 | 3 | 31% | 64% |
| 15 | furnace-18 | Lower Bank / Lower Garden | D | 3 | 28 | 3 | 57% | 59% |
| 16 | furnace-17 | Out Past the Vents / Beyond the Bed | D | 3 | 30 | 2 | 22% | 76% |
| 17 | furnace-6 | Counterphase / One by One | D | 3 | 22 | 2 | 11% | 67% |
| 18 | furnace-19 | Early Arrival / Evening Breeze | D | 4 | 23 | 2 | 32% | 82% |
| 19 | furnace-16 | Second Crossing / Night Visitor | D | 3 | 36 | 2 | 34% | 29% |
| 20 | furnace-20 | Kiln Run / Midnight Garden | E | 3 | 43 | 2 | 22% | 55% |

### Clockwork

| Slot | Board ID | Title | Grade | Par taps | Beats | Window | Offset clear | Exploration restart |
|---:|---|---|:---:|---:|---:|---:|---:|---:|
| 1 | clockwork-1 | Tick / First Wing | A | 1 | 12 | 9 | 100% | 0% |
| 2 | clockwork-2 | Tock / Wingbeat | A | 1 | 18 | 13 | 100% | 0% |
| 3 | clockwork-3 | Set the Hands / Veined Wings | A | 2 | 23 | 7 | 100% | 0% |
| 4 | clockwork-4 | In Step / Unison | A | 2 | 16 | 5 | 100% | 0% |
| 5 | clockwork-5 | Borrowed Time / Dew on the Bark | B | 2 | 27 | 4 | 84% | 0% |
| 6 | clockwork-15 | Counterweight / Swaying Twig | B | 2 | 30 | 7 | 100% | 0% |
| 7 | clockwork-17 | Stolen Minute / In the Shade | B | 2 | 36 | 5 | 100% | 0% |
| 8 | clockwork-8 | Second Hand / Low Perch | B | 2 | 23 | 3 | 70% | 0% |
| 9 | clockwork-9 | Twin Dials / Two Singers | B | 2 | 27 | 4 | 77% | 0% |
| 10 | clockwork-7 | Extra Beat / Sunlit Bark | B | 2 | 43 | 5 | 100% | 0% |
| 11 | clockwork-19 | Split Second / Long Afternoon | B | 2 | 33 | 9 | 100% | 0% |
| 12 | clockwork-10 | Watch Face / Cicada Chorus | B | 2 | 25 | 2 | 84% | 0% |
| 13 | clockwork-6 | Offbeat / Among the Leaves | B | 3 | 22 | 3 | 73% | 0% |
| 14 | clockwork-12 | Upstroke / Rising Song | B | 3 | 22 | 3 | 78% | 0% |
| 15 | clockwork-14 | Time Lock / Brief Opening | C | 3 | 26 | 4 | 82% | 0% |
| 16 | clockwork-18 | Gear Train / Quick Flutter | C | 3 | 44 | 3 | 84% | 0% |
| 17 | clockwork-13 | Hourglass / Clear Wing | C | 3 | 43 | 4 | 57% | 0% |
| 18 | clockwork-16 | Double Chime / Refrain | C | 3 | 36 | 3 | 54% | 0% |
| 19 | clockwork-11 | Downbeat / Descending Song | C | 3 | 27 | 3 | 34% | 0% |
| 20 | clockwork-20 | Clock Tower / Summer Canopy | D | 3 | 87 | 5 | 100% | 0% |

## Portrait route verification

The rules tests replay par and challenge solutions for every portrait board and check that each of its three stars can be earned. [Portrait route fixtures](../test/fixtures/level_routes.json)

### First six portrait chapters

The 96 additions have verified pars of two to six taps. Searching the game simulation found no finish with fewer taps on any of these boards. The par routes range from 12 to 80 beats. A player can earn the pickup, time or bounce challenge on a separate run.

| Chapter | Contrast to try |
|---|---|
| Flip | Backstop rewards a bank off a wall. Third Time Around asks for three passes through a latch. |
| Glass | Bookends ends when the second pane breaks. The Last Pane opens a well after five breaks. |
| Color | Violet Pocket uses one tint. Last Wash sends the light through violet and ivory bars. Stained Glass adds a pane to break. |
| Traffic | Missed Beat allows a gate rebound. Sidestep uses a sweeper. Return Ticket puts a two-pass latch on a timed course. |
| Swivel | Ratchet revisits amber mirrors. Trapdoor adds a tunnel. Breakaway also requires breaking a pane. |
| Trail | Side Stitch wraps sideways. Homeward sends a growing trail back to a well near the launch. Cast Off finishes at a deep well after six bits. |

On the 390 × 650 playfield used by the viewport tests, 33 of the first 120 levels have a well below the opening view. In that audit the first was Twice Round at slot 7 in Flip. The number varies with the playfield dimensions.

### Expansion chapters

All 120 expansion pars were checked by searching for a win below the authored tap count. The replay fixtures collectively earn all 360 expansion stars. A change of edition keeps the layout, schedule, and star targets. At a playfield size of 390 × 650, another 16 boards start with the well below the opening view, bringing the total for the first twelve chapters to 49.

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
