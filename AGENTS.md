# Project instructions

- Respond in English unless the user asks for another language. Use English for documentation, source text, and default player-facing text.

## Gameplay and interface

- Give Zen and Sunday Ink independent themes. Each edition has its own settings, artwork, and theme-specific wording.
- Teach interactions through the game itself. Use visual cues for gestures, give immediate feedback, and keep labels and instructions brief. Give interactive elements accessible names.
- Introduce each new mechanic with a short tutorial bubble on its first level. Pause gameplay until the player taps to continue or performs the prompted action.
- Get the user's approval before adding a new gameplay mechanic. When a rule changes, update the affected design documentation, in-game help, and tutorials in the same change.
- Keep shared rules and controls consistent wherever they appear. When a shared mechanic changes, play through the affected levels and adjust their balance where needed.

## Development and verification

- Use `bin/flutter` for Flutter commands. Run `bin/flutter analyze` and `bin/test` after app changes. Follow the project README for platform builds and archiving.
- Verify native build, input, and layout changes on each affected platform.

## Local storage

- Use `bin/storage apk` for local ARM64 debug APKs. Keep cross-architecture checks and releases on their normal build commands.
- Share a pool of test simulators and emulators across games. Leave the user's playtest device free. Reuse the same compatible test device across runs, preferring one already booted and idle. Boot an existing one in the background before creating another. Create one only if none is suitable. Avoid simultaneous tests on one device. Shut down only devices you started and only when idle. Preserve saved games.
- For each completed app feature or visible fix, include one clear, legible screenshot from the running app inline in the final response. Show the change in use. Keep the image accessible after worktree cleanup. Use the writable output directory provided for the task when available.
- Leave bulk capture flags off. Only save additional visualisations when explicitly requested or strictly necessary. Report tooling-only changes in text. Preserve existing linked files and regression baselines.
- If a file is essential for a check, run the check in disposable scratch with `bin/storage capture -- COMMAND`. Clean up device-side copies as well. Do not persist intermediate frames, videos, HTML reports, galleries, contact sheets or ZIP files unless they are required deliverables. Reference shared artwork once instead of embedding it in every page.
- Keep original art, recovery files, signed archives, symbols and build history safe outside disposable directories. Use existing writable locations for routine checks. Skip optional cleanup if it would need extra access. Preview caches with `bin/storage clean` before retiring a checkout. Run `bin/storage clean --apply` only on an idle checkout after inspecting the candidates. Check ignored and untracked files before removing a worktree. Never clear a whole build tree or shared cache indiscriminately.

## Git

- Work on a `codex/*` branch unless the user authorizes work on `main`. Get explicit authorization for promotion to `main`, pushing, and opening a pull request as separate actions.
- Preserve unrelated work. When asked to commit, stage only the intended files and group related source, tests, and documentation in one commit per cohesive change.
- Keep the commit subject and each body line within 80 characters. When the reason for the change needs explanation, add a blank line and a body of up to three sentences. Check the exact message before committing and omit attribution trailers.
- After a successful promotion, verify that the promoted commit is on the target branch, then remove the feature worktree and delete its local branch. Preserve any unrelated work before cleanup.
