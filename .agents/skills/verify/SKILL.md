---
name: verify
description: Drives the packaged Dimmer menubar app (dist/Dimmer.app) the way a person sees it and runs every check Dimmer has in one command. Use to check the one thing a change to apps/app/Sources/, scripts/bundle.sh or apps/app/assets/ touched. Run every check only when the owner asks, such as before a release, or when asked to prove Dimmer dims, or stays clear at full brightness.
---

# Verify Dimmer

Dimmer has no window a script can click without Accessibility permission. It does take every setting as a launch argument, such as `-brightness 0.5`, and the window server lists its overlay windows. So the driver launches the real packaged app with arguments and reads the window list.

## Run everything

```sh
scripts/check-all
```

It runs, in order, with each step's time: `scripts/verify.sh` (tests, release build, privacy, agent and secret checks), `scripts/mutants` (breaks each model rule and checks a test catches it), `scripts/formal` (the TLA+ model and its mutants, see the `duty-model` skill), `scripts/bundle.sh` (the arm64 app), and `scripts/drive`. On an Apple M4 it takes about 1 to 2 minutes; the budget is 5. It ends with `check-all: green in <N>s`.

## Launch

`scripts/bundle.sh` builds `dist/Dimmer.app`. To start one copy by hand:

```sh
dist/Dimmer.app/Contents/MacOS/Dimmer -loginItemConfigured YES -showAlways YES -brightness 0.5 -enabled YES &
```

`-loginItemConfigured YES` keeps a test copy out of Login Items. `-showAlways YES` keeps it on duty with the lid open. `-tint warm|amber|red|black` sets the color. Arguments last for that launch only; they never change the saved settings. It is ready when a layer-1001 window shows up, about 150 ms after launch.

## Doctor

Before driving, check:

- The screen is awake: `.build/windows 0` lists at least one `screen` line. A sleeping display lists none, and window sizes read wrong. `scripts/drive` wakes it with `caffeinate -u` and keeps it awake while it runs.
- `pgrep -lf MacOS/Dimmer` shows only what you started. The owner's installed copy in /Applications may run; leave it alone. Its windows have another pid, so the checks still hold, but it must not run beside `scripts/bench`, where it skewed idle CPU 24x.

## Drive

```sh
scripts/drive [path/to/Dimmer.app]
```

Each case launches the app with arguments, polls `.build/windows <pid>` (built from `scripts/windows.swift`) every 0.2 s for up to 5 s, requires the expected state on two looks 0.6 s apart, and kills only its own pid. The cases and what each proves are in `features/`.

## Evidence

`.build/drive/<case>.txt` keeps each case's last window list: one line per window, `layer alpha x y width height`, then `screen x y width height builtin`. Cleanup leaves it in place. Attach the lines for the cases a change touched.

Prove the user's path: launch arguments are the same UserDefaults keys the menu and shortcuts write, so they exercise the real load and render path. They do not press keys or click the menu.

## Cleanup

`scripts/drive` kills each pid it started, on exit too. It never kills by name. After a manual launch, `kill <pid>` the one you started.

## What a person still checks

- The menubar icon. On macOS 26 and later, status items are not in the window list, so no script here sees them. The `duty-model` skill proves the icon shows exactly while on duty, in the model.
- The tint's color and the drawn sun icons on screen. `screencapture` needs Screen Recording permission, which the runner lacks.
- Shortcuts and the recorder. Pressing keys needs Accessibility permission. The `ShortcutTests` and the TLA+ model cover the logic.
- The lid itself. `docked-on-duty` runs only while the lid is closed on an external screen; with it open the driver prints `skip`.

Run `/maintain-verification-skill` to keep this map honest as Dimmer changes.
