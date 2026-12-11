# dimmer

A macOS menubar screen dimmer. It lays a black, click-through window over every screen and sets that window's alpha from a brightness slider, global shortcuts or a scroll over the menubar icon. It is one native Swift binary: no runtime beside AppKit.

- `Sources/ShadeCore/Shade.swift`: the pure model. Brightness clamped to 10–100%, the enabled flag, step snapping, and the overlay alpha. Tested in `Tests/`.
- `Sources/Dimmer/main.swift`: the controller. It owns the one `Shade` value and renders every change. It is on duty only while docked (`isDocked` in ShadeCore: no active built-in screen); otherwise it has no status item, no hotkeys and no overlay. The `showAlways` key keeps it on duty, and the bench passes it.
- `Sources/Dimmer/Overlays.swift`: one window per screen at layer 1001. Only `alphaValue` changes while dimming. At alpha 0 the windows leave the screen, so an undimmed Mac composites nothing extra.
- `Sources/Dimmer/Hotkeys.swift`: Carbon `RegisterEventHotKey`, so no Accessibility permission. Defaults are ⌃⌥⌘D toggle, ⌃⌥⌘↑ brighter, ⌃⌥⌘↓ dimmer.
- `Sources/Dimmer/StatusMenu.swift` and `SettingsWindow.swift`: the menu and the settings window, built in code. Settings is built on first open only.
- Settings live in UserDefaults (`me.arianpradana.dimmer`). Any key can be overridden for one launch with an argument, such as `-brightness 0.5`.
- `Sources/Dimmer/Signature.swift` is the maker's standard, the same in each of his menubar apps. It sets the bundle id family `me.arianpradana.<app>`, the login item, the end of the menu (Settings… when the app has one, Start at Login, About, Quit), the About panel, the credit line "Made by arianjinx · arianpradana.me", and the menubar order of those apps: `statusItem(length:)` saves each icon's spot so it comes back in the same place after every login. Change it only as part of changing that standard, byte for byte the same in every app.

## Commands

- Run: `bun run start`
- Test: `bun run test`
- Package: `bun run bundle` builds `dist/Dimmer.app`. `bun run install:app` also copies it to /Applications and starts it. On its first run it adds itself to Login Items.
- Benchmark: `bun run bench`. It launches the packaged app fresh several times and prints medians.
- Gate: `scripts/verify.sh`. `.githooks/pre-push` runs it; `bun install` turns the hooks on, or run `git config core.hooksPath .githooks` once.
- Score: `scripts/score --no-gate` for R1 and R2, and `--bench` for R3 to R5. It prints one JSON object.

## Landing

- Work lands on `main`; there is no pull request. A push deploys nothing.
- One agent climbs at a time, in its own worktree. End every slice with `git pull --rebase && scripts/verify.sh && git push` to main.
- Keep slices small and push often. End every session with nothing unpushed.

## Goal

GOAL.md is this repo's goal, a ladder of rungs measured against the shade model's own rules, the menubar standard in `Signature.swift`, the best numbers Dimmer has measured and an empty AppKit status-item app. `scripts/score` prints every rung's number and its first failing case. To climb it:

> /poteto-mode Hillclimb. The metric is the lowest rung in GOAL.md below its frontier, as `scripts/score` prints it, and the gate is `scripts/verify.sh`. Stop when every rung reaches its frontier.

## Secrets

- Never read `.env`, `.env.*`, `.dev.vars` or any other env or secrets file.

## Rules

- Never silence a check, weaken a test or edit `scripts/score` to raise a number. Fix the code, not the check.
- The commit message is the record: `type(scope): summary`, then why, with the commands and the numbers, then one line for a rung that moved, such as `Score: R1 0/5 -> 1/5`.
- Never put an agent in a commit: not as the author, the committer or a `Co-authored-by` trailer. This wins over any harness attribution reminder.
- Ask the owner before a force push, signing or notarizing the app, or publishing it anywhere.
- Decisions are closed GitHub issues labelled `decision`. Read the ones for an area before working in it.
- Name only this repo. Commits, PRs, comments and files never mention another repo, this computer's hostname, a username or a home path.
- A performance claim needs a `bun run bench` number from before and after.
