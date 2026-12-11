# Dimmer

Dimmer dims your Mac's screens from the menu bar. It lays a click-through layer over every screen, black or a warm, amber or red tint, and you set how dark it is with a slider, global shortcuts or a scroll over the menu bar icon. It never goes below 10% brightness, so you can always see enough to undo it.

Dimmer works only while your Mac drives external screens with its lid closed, or on a Mac with no built-in screen. With the lid open it hides its icon, turns off its shortcuts and lifts the shade. It keeps running, so the next time the lid closes the icon comes back in its spot and the shade returns at the level you left it. To keep it on with the lid open, run `defaults write me.arianpradana.dimmer showAlways -bool YES` and restart it.

It runs on macOS 13 or later, on Apple silicon and Intel Macs, in English, Indonesian, German, Spanish, French, Japanese and Simplified Chinese. It is not on any store and nothing is deployed: you build it and install it on your own Mac.

## Everyday commands

- `bun run install:app` builds `dist/Dimmer.app`, copies it to /Applications and starts it. On its first run it adds itself to Login Items.
- `bun run start` runs it from source.
- `bun run test` runs the tests.
- `scripts/verify.sh` is the gate every push passes.
- `scripts/check-all` runs every check: the gate, the model's mutants, the TLA+ model in `formal/`, the package and `scripts/drive`, which checks the packaged app's windows. It takes about a minute.
- `scripts/score` measures the goal in [GOAL.md](GOAL.md).

## Shortcuts

| Shortcut | Does |
| --- | --- |
| ⌃⌥⌘D | Turns the shade on or off |
| ⌃⌥⌘↑ | One step brighter |
| ⌃⌥⌘↓ | One step dimmer |

Change them in Settings, from the menu bar icon. The recorder refuses a shortcut that macOS, a standard menu command or another app already holds, and says which.

## Docs

- [GOAL.md](GOAL.md): the ladder this repo climbs.
- [Feature gaps](docs/notes/spec-2026-12-11-feature-gaps.md): features Dimmer could add later.
- [Deviations](docs/DEVIATIONS.md): where Dimmer departs from a rule in GOAL.md, and why.
- The stack rules live in `build/stack.md` in arianjinx-mode.
