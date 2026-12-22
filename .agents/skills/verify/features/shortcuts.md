# Shortcuts and the recorder

## Sub-features

- ⌃⌥⌘D toggles, ⌃⌥⌘↑ brightens, ⌃⌥⌘↓ dims.
- Settings records a new shortcut and refuses one macOS, a standard menu command, another Dimmer action or another app holds, with a red line saying which.

## How to get to it (user POV)

Menu › Settings…, then click a shortcut button and press keys.

## Driving it with scripts/drive

Not driven: pressing keys needs Accessibility permission. `ShortcutTests` covers the refusal rules, and the `duty-model` skill proves shortcuts are off while recording.

## Gotchas

- A recorded shortcut is saved as JSON under `hotkey.<action>`. Launch arguments can set it, as `-hotkey.toggle '<>'` clears it.
