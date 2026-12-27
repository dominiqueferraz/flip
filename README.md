# Beam Blips

This Flutter game uses Dart package `beam_blips` and bundle ID `group.kleinfour.games.beamblips` on both iOS and Android. In Classic and Challenge, hold the board before launch to preview the chapter artwork. Sunday Ink shows the whole print and Zen fills the screen. Lift your finger to return to the board and tap to launch. Time launches automatically unless a first lesson is waiting for your tap. During play, tap to flip every linked mirror. In Classic and Challenge, hold to slow down.

Choose **Sunday Ink** or **Zen** on first launch. Open a book on Home, choose a chapter, then tap a level to play. The chapter and level lists scroll to the next playable entry when opened. Tap the star targets in the companion panel to pause. In narrow windows, tap Par or the stars in Sunday Ink, or the stars beside the tap count in Zen. Filled stars stay earned across replays in every book. When a mechanic first appears, its tutorial bubble waits for your tap. Each edition remembers which lessons you have tried. In the first puzzle, the light also pauses before the first mirror so you can tap to turn all mirrors. In the game controls, Home opens the book picker, Book lists the chapters in the current book, and Chapter lists the levels in the current chapter. The same navigation is available on Pause and after a clear. From Pause, **Restart** keeps your stars. On every level, the trash icon (**Reset level stars**) asks for confirmation and restarts that level with zero stars. Previously unlocked levels stay open. While browsing, tap Paused to return to a suspended run. Open **Settings** from Home or Pause. The **General** tab contains play style, speed, sound effects and haptics. Super Fast runs at twice the Normal pace. The **Music** tab controls chapter music. Music, sound effects and haptics each have a separate switch shared by both editions. All three start on. Upgrading preserves a mute from either edition. Open **About** below Settings on Home for the app version and licenses. The original twelve chapters, six Time chapters and six Challenge chapters have separate Zen and Sunday Ink scores. The six studio and space chapters draw on those scores in their respective editions. Sunday Ink’s Time book plays two passes of each one-minute score before looping. The other scores loop after one pass. Music fades out on pause and resumes where you left it. On iOS, choosing a style also sets the Home Screen icon to the Sunday Ink blip or the Zen ball striking a mirror. Both styles share stars across all 360 Classic levels and use the same order within each book. Browse [the art library](art/index.html) or read [the extraction notes](art/README.md) to reuse the artwork.

**Classic** contains the original 360 boards and their saved stars. **Time** opens in both editions when you launch Classic level 1. It contains six chapters of 20 boards. Zen and Sunday Ink track stars, unlocked levels and saved positions separately. Existing shared timed progress carries into both editions on upgrade. At Normal speed, reach the exit in 10 seconds or less for three stars, 12 for two, or 15 for one. Any clear opens the next board. Time starts at three beats per second. Tap **2×** to restart at six beats per second and earn a fourth star by clearing in 5 seconds or less at that pace. Tap it again to restart at Normal speed. The chosen pace carries through retries and the next board until you return Home. The stopwatch measures active seconds at either pace. Holding the screen or space bar keeps the current pace. The fastest routes through blocks, spikes and glass take 26–29 beats, or 8.7–9.7 seconds at Normal and 4.3–4.8 seconds at 2×.

**Time and Challenge** bring back timed gates at 1.5, sweepers at 2.5 and pulsed beams at 3.4. Each returns once per five levels from then on. A closed gate sends the approaching ball back. Cross the moving diamond’s track when it is clear. A dashed beam turns solid on the next beat. Touching a sweeper or occupying a live beam resets the attempt. In Challenge, one hit resets all balls.

**Challenge** unlocks for both editions when you launch the first Classic level. Its lessons cover steering several balls together, shared exits and the Challenge stars. The book has six chapters of 20 levels in each edition. Zen and Sunday Ink each remember their own stars, unlocks and saved position. The first three chapters build from paired turns to two-ball handoffs and shared mirrors. A clean finish requires a shared mirror at opposite angles on 0, 4, 7, 11, 15 and 20 boards across the six chapters. The next two add a third ball and longer sequences. In the last chapter, all three take distinct routes and revisit shared mirrors at opposite angles. The recorded clean routes there take four to seven flips, each with at least a second of leeway at Normal pace. A dot, stripe and chevron distinguish the balls. Tap to turn every mirror together. Balls can cross and can share an exit. On boards with closed exits, collect all the diamonds to open them. During play, holding the board or space bar slows the whole board to 12% of the selected speed. Dock every ball for the first star. The other stars reward finishing without using hold slowdown and finishing without any ball rebounding off a wall, board edge or closed gate. Finish within the displayed tap target for a fourth star. On the 73 boards with a bonus pickup, any ball can take a detour to collect it for a fifth star. Stars accumulate across clears.

Each of the eighteen Classic chapters has 20 levels. Both editions open with One Tap, in Mint Swoosh for Sunday Ink and Flip for Zen. Chapters introduce a mechanic, then combine it with earlier pieces. For example, Priority Mail brings switches and numbered pickups into a two-crate delivery. Clearing a board opens the next level, including across chapter boundaries. You can browse every chapter and replay previously finished levels. The app reads the authored boards, goals and star targets from the [original catalog](assets/levels.json) and [expansion chapters](assets/chapters/). The [product requirements](PRD.md) describe the rules. The [solution audit](docs/solution-audit.md) covers the revised routes, star checks and difficulty curve across all three books. The [level audit](docs/level-audit.md) records earlier designs. Existing saves keep their stars and access to previously unlocked boards.

After Clockwork, six more chapters introduce punctures, pulsed beams, one-way passages, reversible gravity, collapsing floors, shields, and timed turns. Opening lessons teach the new interaction. The chapter then builds from short practice routes and simple combinations to longer routes, tighter turns and more pieces to track. Open **Help** from Pause on any board to browse illustrated mechanics. Select a tab or use the arrows to move one topic at a time. Classic opens at the current chapter’s topic. Time and Challenge open with their controls, goals and scoring rules.

The first three Classic boards give a star for finishing. From **Twice Round** onward, earn two route stars and a star for par or fewer taps. Any clear unlocks the next board, even with no stars. For example, pass a latch exactly twice, cross a dashed beam one beat before it fires, or use a nozzle both active and quiet in a single run. Stars carry over between runs. Try a different mirror turn for a pickup, avoid rebounds, or bypass a tunnel or one-way inlet. On wrapping boards, a star can limit how often you cross an edge. Tap the stars to see the target. You can take your time or hold to slow down at any speed.

You start in ivory in **Spot Color** (Sunday Ink) and **Color** (Zen). The same rules apply on all twelve later boards with tint rings. Steer through rings to match the bars. A mismatch sends you back. Collect violet diamonds in violet and ivory dots in ivory. If you miss one, return in the right color. Every clear advances, even with zero stars. Earn one star for par. The other two reward either a bounce limit and all pickups, or one complete set of each color. You can earn the two colors on separate runs.

Audition the chapter scores in the [Flip](art/music/flip/preview.html), [Glass](art/music/glass/preview.html), [Color](art/music/color/preview.html), [Traffic](art/music/traffic/preview.html), [Swivel](art/music/swivel/preview.html), [Trail](art/music/trail/preview.html), [Masonry](art/music/masonry/preview.html), [Fault Lines](art/music/fault_lines/preview.html), [Switchboard](art/music/switchboard/preview.html), [Freight](art/music/freight/preview.html), [Furnace](art/music/furnace/preview.html), and [Clockwork](art/music/clockwork/preview.html) players. The [timed-book player](art/music/timed/preview.html) lists all six chapters and their recordings in each book. The [Challenge player](art/music/insane/preview.html) pairs each astronomy score with its particle-experiment counterpart. The [loop check](art/music/loops.html) plays the closing and opening phrases of each score in one continuous excerpt.

## Achievements

Open the **Achievements** tab in Settings to browse the shared collection of 82 entries. Zen’s **Seal Album** displays round seals. Sunday Ink’s **Ticket Book** displays the same achievements as paper tickets. Related achievements sit together, with names in alphabetical order and numbered tiers in numerical order. A check marks an earned badge. An unfinished milestone shows its count below the name once progress begins. Creative discoveries stay hidden until earned. On the Cleared card, a new discovery appears below the stars in an **Achievement earned** row. Tap the row to see the badge in the collection. Use the back button to return to the clear card or the screen where you opened Settings.

Each chapter's first clear of its opening board earns its chapter discovery. Other boards can teach one additional interaction or hold one creative discovery. Opening latches on two distinct boards, wrapping and finishing three distinct boards, and using blocks to rebound and finish three distinct timed boards earn mechanic discoveries. Two particular uses reward leaving a fragile floor safely after a rebound and climbing via reversed gravity. Chapter openers have their own discovery. Retrying the same board in either edition cannot add a second board to a count.

Resetting a board preserves its lifetime achievements. Lifetime stars count each board's earned star slots once across both editions. At Normal speed, a faster finish counts toward every qualifying time tier. The 2× star counts toward lifetime stars. Finishing late still counts for completion. A perfected chapter has every star available on its boards. **Both editions** tracks each edition's actual clears and stars separately. Existing shared progress counts toward lifetime milestones. Classic edition-specific credit starts with plays recorded by this version.

## Develop and test

Use Flutter 3.50.x, Python 3.8+, and Git on macOS. iOS builds require Xcode and Android builds require the Android SDK. Run these commands from the project root.

```sh
bin/flutter doctor
bin/flutter pub get
bin/flutter analyze
bin/test
bin/flutter devices
```

The launcher finds Flutter on PATH or in `FLUTTER_ROOT`. Use it for Flutter commands and plugin generation. It prepares a shared Flutter tool so Xcode uses the named app target for plugin registration and prepares framework headers before signing.

```sh
# iOS
bin/flutter run --flavor 'Beam Blips' -d <ios-device-id>

# Android
bin/flutter run -d <android-device-id>
bin/storage apk
```

To play the Masonry, Freight, and Clockwork finales directly, add `--dart-define=MECHANIC_PLAYTEST=true` to either run command. The three-board playtest saves its route stars separately. Switch editions in Settings to play the same route with its other setting, pieces and objectives.

iPhone and Android request portrait orientation. On iPad, you can rotate or resize the window during play. Wide windows, including the open iPhone Duo in landscape, pair the course with a companion panel. Tips float across the gap so both panes stay still when you tap. The panel shows the star targets and larger controls. Tap the targets to pause. In short windows, scroll the panel while the controls stay in view. Narrow windows stack the course and controls again. The puzzles launch downward on six-column courses. Short courses fill the play area and longer courses scroll with the ball. Configure an Android release keystore before distributing a release APK or app bundle.

## Local storage

Include one screenshot of each completed app feature or visible fix in the final response. Show the running app and keep the image accessible after worktree cleanup. Leave bulk capture flags off. Save other visualisations only when explicitly requested or strictly necessary.

If a check needs temporary files, run `bin/storage capture -- COMMAND`. It runs in a fresh working directory with `CAPTURE_DIR` and `TMPDIR` pointing there. Use absolute paths for tools outside that directory. Inspect the results within the command. The directory is removed on success or failure. Files on devices and writes to other locations are outside its scope.

For a feature screenshot, choose a new subdirectory under the task’s writable output directory outside the checkout. Use `bin/storage capture --keep NAME DESTINATION -- COMMAND`. The command must create the named file in the temporary directory. Only explicitly named PNG, JPG and WebP files are copied to a new destination outside the checkout. Keep originals and baselines separate.

Use `bin/storage apk` for ARM64 or add `--target android-x64` for x86-64. It keeps the installable `build/app/outputs/flutter-apk/app-debug.apk`. After a verified build in Git, it removes idle generated debug native libraries and an identical Gradle APK when safe. Use `--keep-intermediates` for incremental debugging. Use normal Flutter commands for releases and multi-architecture checks.

The Gradle wrapper uses the binary distribution. Matching Flutter launcher and SDK versions share one compiled tool across worktrees under `~/Library/Caches/GameArtifacts/flutter-tool`. If the shared cache is read-only, the launcher reuses a matching snapshot or builds in `.dart_tool/flutter-tool`. Xcode archive intermediates are temporary. The verified archive and build history survive cleanup.

Preview checkout-specific caches and Xcode intermediates with `bin/storage clean`. Inspect the list and run `bin/storage clean --apply` only while idle. Cleanup uses Git and `lsof`. Storage commands warn below 75 GiB free.

## iOS archives

The [soundtrack table](soundtrack.md) lists every playable level and its intended score. Check new levels against it and update the table when adding or moving levels. The archive checks use macOS AVFoundation to decode audio and reject empty or silent files.

`bin/archive` builds and verifies the archive without running tests. Run `swift bin/check-audio.swift assets/music/*.wav` to check audio files separately.

Set your Apple developer team in `ios/Flutter/Signing.local.xcconfig` for signed device builds. Git ignores this file.

```xcconfig
DEVELOPMENT_TEAM = YOUR_TEAM_ID
```

Run `bin/archive --no-codesign` to build and verify a local unsigned archive. Run `bin/archive` for a development-signed archive, or `bin/archive --open` to open the verified result in Xcode Organizer. Archives are saved under `~/Developer/GameArtifacts/group.kleinfour.games.beamblips/archives/`. The script checks the scheme, product, bundle ID, version, and build number. It also verifies that the archived app declares `ITSAppUsesNonExemptEncryption` as boolean false. For signed archives it also checks the embedded provisioning profile exists and verifies the code signature.

The next build number starts above the highest saved or verified build, counting each still-pending test run that observed compilation. Linked Git worktrees share history in the primary checkout's `build/ios/archive-history.jsonl`. Before Git initialization the history lives in the project itself. Unsigned previews leave the version and compilation count available for the next signed archive.

The initial version in `pubspec.yaml` is `1.0.0+1`. Use `--patch`, `--minor`, or `--major` for a version bump. Minor and major bumps prompt for confirmation. A verified signed archive normally saves its version and build number to `pubspec.yaml`. For explicit overrides, use `--version` or `--build-number` and add `--save-version` to save the override.
