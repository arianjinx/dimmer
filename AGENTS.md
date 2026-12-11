# dimmer

A macOS menubar screen dimmer. It lays a black, click-through window over every screen and sets that window's alpha from a brightness slider, global shortcuts or a scroll over the menubar icon. It is one native Swift binary: no runtime beside AppKit.

- `Sources/ShadeCore/Shade.swift`: the pure model. Brightness clamped to 10–100%, the enabled flag, step snapping, and the overlay alpha. Tested in `Tests/`.
- `Sources/Dimmer/main.swift`: the controller. It owns the one `Shade` value and renders every change.
- `Sources/Dimmer/Overlays.swift`: one window per screen at layer 1001. Only `alphaValue` changes while dimming. At alpha 0 the windows leave the screen, so an undimmed Mac composites nothing extra.
- `Sources/Dimmer/Hotkeys.swift`: Carbon `RegisterEventHotKey`, so no Accessibility permission. Defaults are ⌃⌥⌘D toggle, ⌃⌥⌘↑ brighter, ⌃⌥⌘↓ dimmer.
- `Sources/Dimmer/StatusMenu.swift` and `SettingsWindow.swift`: the menu and the settings window, built in code. Settings is built on first open only.
- Settings live in UserDefaults (`me.arianpradana.dimmer`). Any key can be overridden for one launch with an argument, such as `-brightness 0.5`.
- `Sources/Dimmer/Signature.swift` is the maker's standard, the same in each of his menubar apps. It sets the bundle id family `me.arianpradana.<app>`, the login item, the end of the menu (Settings… when the app has one, Start at Login, About, Quit), the About panel and the credit line "Made by arianjinx · arianpradana.me". Change it only as part of changing that standard.

## Commands

- Run: `bun run start`
- Test: `bun run test`
- Package: `bun run bundle` builds `dist/Dimmer.app`. `bun run install:app` also copies it to /Applications and starts it. On its first run it adds itself to Login Items.
- Benchmark: `bun run bench`. It launches the packaged app fresh several times and prints medians.
- Gate: `scripts/verify.sh`

## Rules

- Never put an agent in a commit: not as the author, the committer or a `Co-authored-by` trailer.
- Name only this repo. Commits, PRs, comments and files never mention another repo, this computer's hostname, a username or a home path.
- A performance claim needs a `bun run bench` number from before and after.
