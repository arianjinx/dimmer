# On duty only while docked

## Sub-features

- With the lid closed on an external screen: the icon, the shortcuts and the shade.
- With the lid open: nothing, and the saved shade waits.
- `showAlways` keeps it on duty with the lid open.

## How to get to it (user POV)

Close the laptop's lid with an external screen attached.

## Driving it with scripts/drive

`docked-on-duty` launches with `-showAlways NO` and expects the shade. It runs only when no active screen is built in; otherwise the driver prints `skip`.

## Gotchas

- The lid cannot be opened or closed from a script. The `duty-model` skill checks every order of lid, screen and recording changes in TLA+.
