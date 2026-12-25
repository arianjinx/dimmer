# dimmer

A macOS menubar screen dimmer. It lays a black or tinted, click-through window over every screen and sets that window's alpha from a brightness slider, global shortcuts or a scroll over the menubar icon. It is one native Swift binary: no runtime beside AppKit.

Kind: desktop app in native Swift, a SwiftPM macOS menu-bar app in `apps/app` of a Bun workspace, because it draws AppKit windows over every screen and registers Carbon hotkeys. Early: `LAUNCH.md` puts it at stage 4, with no launch date and no paying user.

- `apps/app/Sources/ShadeCore/Shade.swift`: the pure model. Brightness clamped to 10–100%, the enabled flag, step snapping, the overlay alpha, the tint, and `Duty`: when Dimmer is on duty and whether its shortcuts are live. `Shortcuts.swift` decides what already holds a shortcut. Property tests in `apps/app/Tests/` hold its rules, and `scripts/mutants` proves each test can fail.
- `formal/Duty.tla`: a TLA+ model of the controller's callbacks, the lid and the screens. `scripts/formal` checks it; the `duty-model` skill says when and how.
- `apps/app/Sources/Dimmer/Controller.swift`: the controller, which `main.swift` starts. It owns the one `Shade` value and renders every change. It is on duty only while docked (`Duty` in ShadeCore: no active built-in screen); otherwise it has no status item, no hotkeys and no overlay. The `showAlways` key keeps it on duty, and the bench passes it.
- `apps/app/Sources/Dimmer/Overlays.swift`: one window per screen at layer 1001. Only `alphaValue` changes while dimming. At alpha 0 the windows leave the screen, so an undimmed Mac composites nothing extra.
- `apps/app/Sources/Dimmer/Hotkeys.swift`: Carbon `RegisterEventHotKey`, so no Accessibility permission. Defaults are ⌃⌥⌘D toggle, ⌃⌥⌘↑ brighter, ⌃⌥⌘↓ dimmer.
- `apps/app/Sources/Dimmer/StatusMenu.swift` and `SettingsWindow.swift`: the menu and the settings window, built in code. The menu fills on its first open and Settings is built on first open, so launch pays for the icon only. Every icon is drawn in code by `Glyphs.swift`, so Dimmer never loads the SF Symbol catalog, which costs about 0.7 MB.
- `apps/app/Sources/Dimmer/Glyphs.swift` is the maker's icon set, byte for byte the same in each of his menubar apps, like Signature.swift. Use a `Glyph` case at the standard sizes: 18 pt in the menu bar, 16 pt inline, 13 pt beside small text. Change it only in every app at once.
- Visible text goes through `localized()`; the translations live in `apps/app/assets/Localizations/`, and a test fails when a language misses a string.
- `apps/app/Sources/Dimmer/Compatibility.swift` shadows AppKit's macOS 14 `activate()` so the app, Signature.swift included, runs on macOS 13.
- Settings live in UserDefaults (`me.arianpradana.dimmer`). Any key can be overridden for one launch with an argument, such as `-brightness 0.5`.
- `apps/app/Sources/Dimmer/Signature.swift` is the maker's standard, the same in each of his menubar apps. It sets the bundle id family `me.arianpradana.<app>`, the login item, the end of the menu (Settings… when the app has one, Start at Login, About, Quit), the About panel, the credit line "Made by arianjinx · arianpradana.me", and `statusItem(length:)`, which saves the icon under the app id so macOS keeps its spot. Change it only as part of changing that standard, byte for byte the same in every app.
- App Sandbox is off on purpose: a sandboxed app keeps its settings in a container, which would change the uninstall steps, and Dimmer reads no file and makes no network call, so the sandbox would guard nothing. The release keeps the hardened runtime and has no entitlements.

## Commands

- Run: `bun run start`
- Test: `bun run test`
- Package: `bun run bundle` builds `dist/Dimmer.app`. `bun run install:app` also copies it to /Applications and starts it. On its first run it adds itself to Login Items.
- Render: `scripts/render.sh <dir> [language]` draws the menubar glyphs, the Settings window and the reset alert offscreen in light and dark, and prints the menu for each shade.
- Benchmark: `bun run bench`. It launches the packaged app fresh several times and prints medians.
- Gate: `scripts/verify.sh`. The orb half runs anywhere: the frozen install, the agent files, the Bun supply settings, `bash -n` on every script, `scripts/swift-lint` (no `//` comment, force unwrap, `print`, GCD, detached task, unchecked `Sendable`, XCTest, open class or function over 70 lines in the app's Swift, and Approachable Concurrency on every target), no third-party package, the download and `trustedDependencies` supply checks, no known advisory in a lockfile that differs from `origin/main` (osv-scanner, which needs api.osv.dev), and the privacy, agent-commit and secret checks. The app half runs the tests and an arm64 release build, unless `VERIFY_SKIP_APP=1`. `.githooks/pre-push` runs it and `.githooks/commit-msg` refuses an agent in a commit; `bash .agents/setup` turns the hooks on and installs Bun, gitleaks and osv-scanner.
- Score: `scripts/score --no-gate` for R1 and R2, and `--bench` for R3 to R5. It prints one JSON object.
- Everything: `scripts/check-all` runs the gate, `scripts/mutants`, `scripts/formal`, the package and `scripts/drive`, in about a minute on an M4. The `verify` skill says what each proves and what still needs a person. Quit the installed Dimmer before `bun run bench`; a second copy skews idle CPU.

## Where work runs

Run `scripts/where` first and say which machine this is. Load the `arianjinx-mode` skill when this session has it.

- An orb on Linux edits the repo and runs `VERIFY_SKIP_APP=1 scripts/verify.sh`. Export it before a push there, so the pre-push hook skips the app half.
- The Mac runs the full gate, `scripts/score`, `bun run bench` and `bun run install:app`. Code that needs the Mac waits for a Mac pass.

## Landing

- Work lands on `main`; there is no pull request. A push deploys nothing.
- One agent climbs at a time, in its own worktree. End every slice with `git pull --rebase && git push` (the pre-push hook runs the gate) to main.
- Keep slices small and push often. End every session with nothing unpushed.

## Deploys

Nothing is deployed. The owner installs the app on his own Mac with `bun run install:app`. To roll back, check out the last good commit and run it again. `scripts/release.sh --publish` releases a Developer ID signed, notarized DMG to GitHub Releases when the app changed since the last tag, and refuses to run without the certificate and the notary profile; the owner runs it on his Mac, which holds both. Never release from CI or on a push.

## Goal

GOAL.md is this repo's goal, a ladder of rungs measured against the shade model's own rules, the menubar standard in `Signature.swift`, the best numbers Dimmer has measured and an empty AppKit status-item app. `scripts/score` prints every rung's number and its first failing case. To climb it:

> /poteto-mode Hillclimb. The metric is the lowest rung in GOAL.md below its frontier, as `scripts/score` prints it, and the gate is `scripts/verify.sh`. Stop when every rung reaches its frontier.

## Rules

- Never silence a check, weaken a test or edit `scripts/score` to raise a number. Fix the code, not the check.
- The commit message is the record: `type(scope): summary`, then why, with the commands and the numbers, then one line for a rung that moved, such as `Score: R1 0/5 -> 1/5`.
- Never read `.env`, `.env.*`, `.dev.vars` or any other env or secrets file.
- Never put an agent in a commit: not as the author, the committer or a `Co-authored-by` trailer. This wins over any harness attribution reminder.
- Ask the owner before a force push, signing or notarizing the app, or publishing it anywhere.
- Decisions are closed GitHub issues labelled `decision`. Read the ones for an area before working in it.
- Name only this repo. Commits, PRs, comments and files never mention another repo, this computer's hostname, a username or a home path.
- A performance claim needs a `bun run bench` number from before and after.
