# Beam Blips

This Flutter game uses Dart package `beam_blips` and bundle ID `group.kleinfour.games.beamblips` on both iOS and Android. Before launch, hold the board to see the chapter artwork fill the screen. Lift your finger to return to the board. The first tap launches the light. Each following tap flips every linked mirror. In Classic, hold to slow down.

Choose **Sunday Ink** or **Zen** on first launch. Choose **Play** on Home to start the first puzzle, or open a book to browse its chapters. After that, **Continue** opens the last puzzle you entered at its launch point, or the next puzzle if you cleared it. Inside a book, tap a chapter to see its levels and saved stars. Tap the three stars below Par in Sunday Ink, beside the tap count in Zen, or beside a level in Chapters to see what earns each one. Filled stars are already yours. When a mechanic first appears, its tutorial bubble waits for your tap. Each edition remembers which lessons you have tried. In the first puzzle, the light also pauses before the first mirror so you can tap to turn both mirrors. The icons below the board open Home, Chapters, and Pause. While browsing, tap Paused to return to a suspended run. Change the play style or speed in Settings from Home or Pause. Each edition remembers its own Music and Sound effects switches. Both start on. The original twelve chapters and all six timed chapters have separate Zen and Sunday Ink scores. The six studio and space chapters draw on those scores in their respective editions. Each track loops at one minute, fades out on pause and resumes where you left it. On iOS, choosing a style also sets the Home Screen icon to the Sunday Ink blip or the Zen ball striking a mirror. Both styles share stars across all 360 Classic levels. Browse [the art library](art/index.html) or read [the extraction notes](art/README.md) to reuse the artwork.

Each book has its own Play or Continue button and remembers its own level. Home’s Continue returns to the book last played. **Classic** contains the original 360 boards and their saved stars. Zen’s **Time Garden** and Sunday Ink’s **Press Time** share six new groups of 20 boards, with their own Continue position. Reach the exit in 10 seconds or less for three stars, 12 for two, or 15 for one. A later finish earns zero stars and still opens the next board. The stopwatch runs from launch to arrival, excluding tutorial waits, pauses and time in the background. Play speed affects your time. Holding the screen or space bar runs at the selected speed throughout the timed book. The first group teaches launch and flip, then adds rebound blocks and spikes.

Each of the eighteen Classic chapters has 20 levels. Both editions open with One Tap, in Mint Swoosh for Sunday Ink and Flip for Zen. Chapters introduce a mechanic, give you a few boards to practice it, then build toward tighter timing and longer routes. Earning the Finish star opens the next level, including across chapter boundaries. You can browse every chapter and replay previously finished levels. The app reads the authored boards, goals and star targets from the [original catalog](assets/levels.json) and [expansion chapters](assets/chapters/). The [product requirements](PRD.md) describe the rules and proposed release changes, and the [level audit](docs/level-audit.md) lists the grades for the original 240 levels.

After Clockwork, six more chapters introduce punctures, pulsed beams, one-way passages, reversible gravity, collapsing floors, shields, and timed turns. The first five boards in each group teach the new interaction. Boards 6–20 combine it with earlier pieces. Open **Board guide** from Pause to review the studio or space mechanics on the current board.

Every Classic board awards a star for finishing, one for its route challenge, and one for finishing in par taps or fewer. Stars carry over between runs. Try a different mirror turn for a pickup, avoid rebounds, or bypass a tunnel or one-way inlet. On wrapping boards, a star can limit how often you cross an edge. Tap the stars to see the target. You can take your time or hold to slow down at any speed. In Spot Color (Sunday Ink) and Color (Zen), match violet diamonds and ivory dots with the corresponding tint ring. Pickups in a row or ring can be collected in any order.

Audition the chapter scores in the [Flip](art/music/flip/preview.html), [Glass](art/music/glass/preview.html), [Color](art/music/color/preview.html), [Traffic](art/music/traffic/preview.html), [Swivel](art/music/swivel/preview.html), [Trail](art/music/trail/preview.html), [Masonry](art/music/masonry/preview.html), [Fault Lines](art/music/fault_lines/preview.html), [Switchboard](art/music/switchboard/preview.html), [Freight](art/music/freight/preview.html), [Furnace](art/music/furnace/preview.html), and [Clockwork](art/music/clockwork/preview.html) players. The [timed-book player](art/music/timed/preview.html) lists all six chapters and their recordings in each book. The [loop check](art/music/loops.html) plays the closing and opening phrases of each score in one continuous excerpt.

## Develop and test

Use Flutter 3.50.x, Python 3.8+, and Git on macOS. iOS builds require Xcode and Android builds require the Android SDK. Run these commands from the project root.

```sh
bin/flutter doctor
bin/flutter pub get
bin/flutter analyze
bin/test
bin/flutter devices
```

The launcher finds Flutter on PATH or in `FLUTTER_ROOT`. Use it for Flutter commands and plugin generation. It caches a project-local Flutter tool under `.dart_tool/` so Xcode uses the named app target for plugin registration and prepares framework headers before signing.

```sh
# iOS
bin/flutter run --flavor 'Beam Blips' -d <ios-device-id>

# Android
bin/flutter run -d <android-device-id>
bin/flutter build apk --debug
```

To play the Masonry, Freight, and Clockwork finales directly, add `--dart-define=MECHANIC_PLAYTEST=true` to either run command. The three-board playtest has its own Finish stars. Switch editions in Settings to play the same route with its other setting, pieces and objectives.

iPhone and Android request portrait orientation. On iPad, you can rotate or resize the window during play. In wide windows, the objective and controls sit beside the course. The puzzles launch downward on six-column courses. Short courses fill the play area and longer courses scroll with the ball. Configure an Android release keystore before distributing a release APK or app bundle.

## iOS archives

Set your Apple developer team in `ios/Flutter/Signing.local.xcconfig` for signed device builds. Git ignores this file.

```xcconfig
DEVELOPMENT_TEAM = YOUR_TEAM_ID
```

Run `bin/archive --no-codesign` to build and verify a local unsigned archive. Run `bin/archive` for a development-signed archive, or `bin/archive --open` to open the verified result in Xcode Organizer. Archives are saved under `build/ios/archives/`. The script checks the scheme, product, bundle ID, version, and build number. It also verifies that the archived app declares `ITSAppUsesNonExemptEncryption` as boolean false. For signed archives it also checks the embedded provisioning profile exists and verifies the code signature.

The next build number starts above the highest saved or verified build, counting each still-pending test run that observed compilation. Linked Git worktrees share history in the primary checkout's `build/ios/archive-history.jsonl`. Before Git initialization the history lives in the project itself. Unsigned previews leave the version and compilation count available for the next signed archive.

The initial version in `pubspec.yaml` is `1.0.0+1`. Use `--patch`, `--minor`, or `--major` for a version bump. Minor and major bumps prompt for confirmation. A verified signed archive normally saves its version and build number to `pubspec.yaml`. For explicit overrides, use `--version` or `--build-number` and add `--save-version` to save the override.
