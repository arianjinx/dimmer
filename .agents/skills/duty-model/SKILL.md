---
name: duty-model
description: Model-checks Dimmer's on-duty logic (lid closed or open, screens plugged and unplugged, shortcut recording, the status item and the overlay windows) with TLA+ in formal/Duty.tla. Use before changing Controller in apps/app/Sources/Dimmer/Controller.swift, Overlays.swift, the Duty or isDocked code in apps/app/Sources/ShadeCore/Shade.swift, or SettingsWindow's recording, and when a bug report says the shade showed on the laptop screen, a screen stayed undimmed, the icon stayed after the lid opened, or a shortcut fired while recording.
---

# Dimmer duty model

Dimmer must dim only while the lid is closed on an external screen, and it must not leave a shade where none belongs. Tests check the cases someone wrote down. `formal/Duty.tla` checks every order of AppKit callbacks and window-server changes for a Mac with a built-in screen and two external screens.

## Run it

```sh
scripts/formal              # the model, then 7 broken copies that must each fail; about 7 s
scripts/formal --no-mutants # the model only; about 1 s
```

It needs Java 11 or later. It downloads tla2tools v1.7.4 to `~/.cache/tlaplus/v1.7.4/` on first use and checks its SHA-256. A pass prints `formal: ... 46712 distinct states found` and `formal mutants: 7/7 caught`. `scripts/check-all` runs it with every other check.

## What it promises

The model checks each property in every reachable state. "Settled" means no screen change is waiting for the main thread and at least one screen is on.

| Property | Plain promise | Harm if broken |
|---|---|---|
| `ShortcutsOnlyOnDuty` | Global shortcuts are registered only while on duty and not recording. | ⌃⌥⌘↑ swallows another app's keys with the lid open, or the recorder never sees the keys. |
| `IconOnlyOnDuty` | The status item exists exactly while on duty. | The icon stays with the lid open. |
| `NoShadeWhenUndimmed` | No overlay window is ordered in at full brightness, with the shade off, or off duty. | An invisible window sits over every screen, costing compositing. |
| `KnowsTheLid` | Once settled, Dimmer's lid state matches the screens. | Dimmer dims with the lid open, or never comes on duty. |
| `LaptopNeverShaded` | Once settled, no shade sits on the built-in screen, unless `showAlways` is set. | The laptop screen goes dark when the lid opens. |
| `EveryScreenShaded` | Once settled while dimming, every active screen has a shade. | A monitor plugged in while dimmed stays bright. |

Brightness numbers, the 10% floor and stepping are not here; the `Properties` suite in `apps/app/Tests/ShadeCoreTests/` holds them, and `scripts/mutants` proves those tests can fail.

## How the model maps to the code

Each action is one main-thread callback. AppKit runs a callback to its end before the next one, so each one is a single step.

| Model action | Code |
|---|---|
| `Init` | `Controller.start`'s first `dockChanged`, which runs before `app.run` |
| `LidOpen`, `LidClose`, `Plug`, `Unplug` | the window server changing the active screens; windows on a removed screen move to one that is left (`Move`) |
| `DisplaySleep`, `DisplayWake` | every display sleeping, which leaves no active screen and posts nothing, and waking, which posts `NSWorkspace.screensDidWakeNotification` but no screen-parameters change |
| `Notify` | the `didChangeScreenParametersNotification` and `screensDidWakeNotification` observers in `Controller.start`, which call `Controller.screensChanged`: `dockChanged()`, then `overlays.screensChanged()` |
| `Hotkey` | `hotkeyPressed` in `Hotkeys.swift`, then `Controller.perform` |
| `SetLevel` | the menu slider and the scroll monitor: `Controller.setBrightness` |
| `MenuToggle` | the Dim Screens item: `Controller.perform(.toggle)` |
| `SetRecording` | `SettingsWindow.record` and `stopRecording`, through `Controller.setRecording` |
| `Render(a)` | `Overlays.render(alpha:)`, with `rebuild` when no window exists |
| `OnDuty`, `HotkeysLive`, `docked` | `Duty.onDuty`, `Duty.hotkeysLive`, `Duty.docked` in `Shade.swift` |

Brightness is three levels, where level 3 is 100%. The overlay color does not change which windows show, so the model leaves it out.

## Reading a failure

Read every TLC result with the pstack `/statechart` skill. It turns an invariant violation into its shortest path in plain words, and draws the state chart when the model passes.

Then retell the trace in the code's words, one callback per line, such as: "lid closed on e1 while dimming; the settings window starts recording; e2 is plugged in; dockChanged re-registers the shortcuts while recording."

- **A real bug:** each step in the trace is something the Swift code does. Report it with that retelling. Do not weaken the property or the model to make it pass.
- **A modeling error:** a step in the trace cannot happen in the code, such as two callbacks merging, or a window moving to a screen the window server never offers. Fix the model so it matches the code, and say which line of code shows it.

## When the code changes on purpose

1. Change the matching action in `formal/Duty.tla` so it does what the new code does, step for step.
2. If the change adds a promise, add an invariant to `formal/Duty.cfg` and a row to the `mutants` list in `scripts/formal` that breaks it the way the code could break, and see it caught.
3. Run `scripts/formal` and get 6/6 or more.
4. Move the sync commit below forward, only after you have read the covered code at the new commit and confirmed the model still describes it.

## Coverage record

- `apps/app/Sources/Dimmer/Controller.swift`: `Controller.start`, `screensChanged`, `dockChanged`, `setRecording`, `registerHotkeys`, `render`, `perform`, `setBrightness`, `record` (it registers once to learn whether macOS refuses a key, then leaves registration as `hotkeysLive` says, inside one callback), `setTint` (repaints only)
- `apps/app/Sources/Dimmer/Overlays.swift`: `render(alpha:)`, `screensChanged`, `rebuild`
- `apps/app/Sources/ShadeCore/Shade.swift`: `isDocked`, `Duty`
- `apps/app/Sources/Dimmer/SettingsWindow.swift`: `record`, `stopRecording`

Last confirmed against commit `d6c2dcc`. If `git log d6c2dcc..HEAD -- <the files above>` lists commits, check that the model still describes them before trusting a pass.

## What it does not cover

- Timing inside the window server. Between a screen change and its notification, the trace can show a shade on the laptop screen for that gap. The properties marked "once settled" hold only after the notification.
- More than two external screens, and which screen is main.
- The real Carbon, AppKit and window-server behavior. The model assumes `RegisterEventHotKey`, `orderOut` and `orderFrontRegardless` do what their names say.
- Brightness arithmetic; see the `Properties` suite.
