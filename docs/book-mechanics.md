# Time and Challenge mechanics review

This is a historical baseline. See the [solution audit](solution-audit.md) for updated hardware and route checks.

The review starts at displayed board 4 of each book. Both editions use the same routes. The two books keep their layouts, timing, par values and star rules.

## Time

The [race tests](../test/timed_books_test.dart) verify a fastest route of 26–29 beats and a slower clear on each of these 117 boards. Linked turns affect the medal window throughout. Glass is consequential wherever it appears because breaking it is required for a clear.

A separate reachability pass found **35 of 177 spikes** and **70 of 226 blocks** that cannot be contacted. This affects 86 boards. On 31 boards every such obstacle is reachable. The first priorities for a future revision are 1.8 Second Split and 5.19 Crossing West. On these boards a whole obstacle type is out of reach. A useful replacement position should cut off a plausible wrong turn or supply an actual bank, while preserving both the fast and slower solutions.

For this pass, start a queue with the launched state, advance one beat and try both orientations whenever the destination is a linked mirror, including a rebound. Record the attempted cell on each bounce or puncture. Discard collisions and clears. Revisit a position and incoming heading only if the glass state changed. No other moving pieces change these layouts. Free choice at the next mirror makes the current angle irrelevant for reachability. This search has no tap or beat cutoff.

The following table lists only boards with unreachable hardware. Coordinates run from A at the left to F at the right and from 1 at the top. Numbers follow the book order, independent of saved IDs.

| Board | Sunday Ink / Zen | Unreachable spikes | Unreachable blocks |
|---|---|---|---|
| 1.6 | Lap Hand / Slant of Light | — | A5 |
| 1.8 | Second Split / Two Marks | — | E9 |
| 1.12 | Home Turn / Westward | — | F2 |
| 1.15 | Kickback / Turning Shade | — | A3 |
| 1.20 | Stop the Watch / High Noon | — | A4 |
| 2.1 | Wrong Platform / The Spout | — | D1 |
| 2.2 | Return Ticket / The Weir | — | A6 |
| 2.3 | Next Departure / Lower Bowl | — | E2 |
| 2.4 | Express Lane / Second Drop | — | E4 |
| 2.6 | Passing Loop / Turn the Stream | — | A8 |
| 2.8 | Ticket Window / Clay Lip | — | B5 |
| 2.9 | Northbound / Narrow Neck | — | A3 |
| 2.10 | Short Transfer / Waterline | — | E3 |
| 2.11 | Final Call / Last Measure | — | B1 |
| 2.13 | Signal Box / Upper Bowl | — | B3 |
| 2.14 | Right on Time / Full Vessel | — | F2 |
| 2.15 | Through Train / Two Vessels | — | C6 |
| 2.16 | Missed Connection / Level Mark | — | D9 |
| 2.17 | Fast Service / Return Flow | — | C3 |
| 2.18 | Change Here / Shallow Pool | — | C3 |
| 2.19 | Last Connection / Still Surface | — | F7 |
| 2.20 | Points Ahead / Overflow | — | B4 |
| 3.1 | First Layer / First Grain | — | F9 |
| 3.2 | Shell Bed / Glass Neck | — | F4 |
| 3.3 | Last Layer / The Final Thread | — | F4 |
| 3.8 | The Present / Settled Sand | — | C7 |
| 3.10 | Sandstone / Shifting Sand | — | E8 |
| 3.11 | Rock Record / Soft Drift | — | D5 |
| 3.12 | Lost Coast / Low Tide | — | E2 |
| 3.13 | Ammonite / Lower Bulb | — | F1 |
| 3.14 | Thin Stratum / Last Grains | — | E9 |
| 3.15 | Fault Line / Golden Thread | — | D2 |
| 3.16 | Bone Bed / Twin Chambers | — | C6 |
| 3.17 | Sediment / Falling Line | — | D5 |
| 3.18 | Buried Track / Narrow Fall | — | F8 |
| 3.19 | Old River / Return Fall | — | E3 |
| 4.2 | Aperture / A Thin Taper | C5 | A7 |
| 4.3 | Cut Light / Warm Edge | A5 | — |
| 4.4 | Short Exposure / First Bell | B3 | A1 |
| 4.5 | Two Stops / Wax Pool | A7 | — |
| 4.6 | Light Leak / Short Wick | — | F9 |
| 4.7 | First Exposure / First Flame | B1 | — |
| 4.8 | Last Frame / Ember Line | A2 | E4 |
| 4.9 | Burn In / Low Flame | — | D2 |
| 4.10 | Half Frame / Fallen Pin | B9 | F3 |
| 4.11 | Fixing Time / Even Glow | C9 | — |
| 4.12 | Test Strip / Quiet Wick | F1 | — |
| 4.13 | Lights Up / Afterglow | — | F8 |
| 4.14 | Set the Dial / Wax Line | — | A5 |
| 4.15 | Deep Shadow / Second Flame | E3 | F5 |
| 4.17 | Stop Bath / Lower Notch | — | B3 |
| 4.18 | Red Light / Upper Notch | A2 | C8 |
| 4.19 | Final Print / Last Pin | A2 | — |
| 4.20 | Contact Sheet / Brass Pin | F1 | D8 |
| 5.1 | First Meridian / Incense Seal | A4 | — |
| 5.2 | Cable Time / Second Ember | A3 | D2 |
| 5.4 | Ahead of Time / Slow Spiral | F3 | — |
| 5.5 | Eastbound / Inner Coil | B7 | F6 |
| 5.6 | Date Line / The Next Turn | B9 | A2 |
| 5.8 | World Time / Spent Seal | F3 | — |
| 5.9 | Two Capitals / Unbroken Line | — | F9 |
| 5.10 | Local Noon / First Ember | — | E6 |
| 5.11 | Westbound / Twin Coils | C2 | F9 |
| 5.14 | Daylight / The Narrow Coil | A5 | — |
| 5.16 | Same Moment / Last Thread | — | C9 |
| 5.17 | Overnight / Turning Smoke | F6 | C3 |
| 5.18 | Hour Offset / Fine Powder | A1 | — |
| 5.19 | Crossing West / Pine Resin | F1, C9 | — |
| 6.1 | Late Wire / Rising Weight | — | E2 |
| 6.2 | Stop Press / Long Descent | F1 | — |
| 6.3 | Fast Proof / Brass Teeth | — | C1 |
| 6.4 | Second Proof / Second Weight | F8 | — |
| 6.6 | Night Editor / Dawn Winding | E3 | — |
| 6.7 | Extra Edition / Turning Wheel | B1 | — |
| 6.8 | Photo Desk / Hour Mark | A5 | B9 |
| 6.10 | Front Page / Sliding Mark | — | D8 |
| 6.11 | Breaking Story / Top Wheel | — | A6 |
| 6.12 | Night Run / Pale Window | C1 | — |
| 6.13 | Copy Flow / Unequal Hours | — | D2 |
| 6.14 | Last Call / First Sun | A4 | F8 |
| 6.15 | Final Edition / Daybreak | B7 | A1 |
| 6.16 | Late Copy / Deep Chime | — | D7 |
| 6.17 | Press Check / Morning Bell | A6 | A8 |
| 6.18 | News Desk / Passing Bell | — | D3, C7 |
| 6.19 | Page One / Last Winding | A1 | A9 |
| 6.20 | First Copy / First Chime | — | E1 |

## Challenge

The [clean routes and bonus detours](../test/fixtures/insane_routes.json) were replayed for all 117 boards. Every linked mirror is used across each board’s recorded routes. The [route tests](../test/insane_routes_test.dart) also check the tap windows. On 107 boards every ball turns at least once on the direct route. The final chapter requires three different paths and opposite-angle handoffs at shared mirrors.

On ten boards one ball never touches a mirror on either recorded path, where a detour exists. This is strongest as a lesson when the straight ball supplies a pickup or shares an exit. Six boards give the straight ball an independent exit without a required pickup. These are Tracker Planes and all five flagged boards in chapter 4. A later turn for the straight ball could compete with the other ball’s return for the bonus. These observations concern the verified solutions, without ruling out other routes.

| Board | Sunday Ink / Zen | What the straight ball contributes |
|---|---|---|
| 1.4 | Common Port / One Hollow | Reaches the same exit as its partner. This is the first shared-exit lesson. |
| 1.5 | Tracker Planes / Outer Fold | Docks in its own exit while the other ball handles both turns. |
| 2.1 | Injection / First Contact | Uses the shared exit while the other ball changes lanes. |
| 3.5 | Gas Volume / Ion Wind | Collects a required pickup on the vertical lane. |
| 3.6 | Charge Drift / Dust Shell | Takes a required pickup just before the lower exit. |
| 4.1 | Three Signals / Third Light | Docks directly while the other two each need one turn. |
| 4.2 | Deep Pool / Across the Haze | Heads straight up to a separate exit. Only the other two turn. |
| 4.3 | Common Tank / One Channel | Takes the middle exit while the other two share the bottom left exit. |
| 4.4 | Water Line / Blue Knot | Heads straight up the left boundary to an independent exit. |
| 4.7 | Single Window / Convergence | Takes the right exit while both turning balls share the left exit. |
