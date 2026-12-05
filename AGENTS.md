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
- Verify native build, input, and layout changes on each affected platform. For automated simulator tests, leave the user's playtest device available. Reuse a compatible test simulator, booting it in the background if needed. Create one only when no suitable simulator exists.
- Always show a screenshot of the feature in the final response. Capture it in the running game, navigate to the state that demonstrates the change, and inspect the image for legibility before sharing it.

## Git

- Work on a `codex/*` branch unless the user authorizes work on `main`. Get explicit authorization for promotion to `main`, pushing, and opening a pull request as separate actions.
- Preserve unrelated work. When asked to commit, stage only the intended files and group related source, tests, and documentation in one commit per cohesive change.
- Keep the commit subject and each body line within 80 characters. When the reason for the change needs explanation, add a blank line and a body of up to three sentences. Check the exact message before committing and omit attribution trailers.
- After a successful promotion, verify that the promoted commit is on the target branch, then remove the feature worktree and delete its local branch. Preserve any unrelated work before cleanup.
