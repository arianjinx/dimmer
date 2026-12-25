<p><img src="docs/icon.png" width="96" height="96" alt="Dimmer icon"></p>

# Dimmer

macOS menu bar app that dims your screens below their lowest brightness. One native Swift binary.

![Dimmer's menu bar icon, brightness slider and Settings](docs/screenshot.png)

Dimmer makes your screens darker than their lowest brightness setting. It lays a click-through layer over every screen, in black or a warm, amber or red tint. You set how dark it is with a slider, a global shortcut or a scroll over the menu bar icon. It never goes below 10% brightness, so you can always see enough to undo it.

Dimmer works while your Mac drives external screens with its lid closed, or on a Mac with no built-in screen. With the lid open, it hides its icon, turns off its shortcuts and lifts the shade. It keeps running, so the next time you close the lid, the icon and the shade come back as you left them.

## Install

1. Download `Dimmer-<version>.dmg` from the [latest release](https://github.com/arianjinx/dimmer/releases/latest).
2. Open the DMG and drag Dimmer onto the Applications folder.
3. Open Dimmer from Applications. Its sun icon appears in the menu bar.

Dimmer needs macOS 13 or later on a Mac with Apple silicon. Each release is signed and notarized by Apple, so it opens with no warning. On its first run it adds itself to System Settings › General › Login Items & Extensions (Login Items on macOS 13 and 14), so it starts each time you log in. Turn that off with Start at Login in its menu.

## Use

| Shortcut | What it does |
| --- | --- |
| ⌃⌥⌘D | Turns the shade on or off |
| ⌃⌥⌘↑ | One step brighter |
| ⌃⌥⌘↓ | One step dimmer |

Change the shortcuts, the tint and the step size in Settings, from the menu bar icon. The shortcut recorder refuses a shortcut that macOS, a standard menu command or another app already uses, and says which.

To keep Dimmer working with the lid open, run this command and then quit and reopen Dimmer:

```sh
defaults write me.arianpradana.dimmer showAlways -bool YES
```

Dimmer is in English, Indonesian, German, Spanish, French, Japanese and Simplified Chinese.

## Permissions

Dimmer asks for no permissions. Its global shortcuts use the macOS hotkey service, which needs no Device Control and Data Access permission (called Accessibility before macOS 27). It makes no network connections.

## Uninstall

1. Open the Dimmer menu and turn off Start at Login.
2. Choose Quit Dimmer from the same menu.
3. Drag Dimmer from Applications to the Trash.
4. To remove its settings too, run:

   ```sh
   defaults delete me.arianpradana.dimmer
   ```

## Build from source

You need a Mac with Apple silicon, Xcode with Swift 6.2 or later, and [Bun](https://bun.sh).

```sh
bash .agents/setup
bun run install:app
```

`bun run install:app` builds `dist/Dimmer.app`, copies it to Applications and opens it. It needs a Developer ID or Apple Development certificate. Without one, run `scripts/bundle.sh` and open the app in `dist/`. `scripts/release.sh` builds the DMG for a release. [AGENTS.md](AGENTS.md) lists every command and how the code is laid out, [GOAL.md](GOAL.md) holds the goals the project measures itself against, and [docs/DEVIATIONS.md](docs/DEVIATIONS.md) says where Dimmer departs from them.

## Contributing

This is a personal project. Open an issue before you send a pull request.

## License

[MIT](LICENSE), © 2026 Arian Pradana.

Made by [arianjinx](https://arianpradana.me).
