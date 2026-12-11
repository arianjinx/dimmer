# Intel Macs

## Sub-features

- `dist/Dimmer.app` holds an arm64 and an x86_64 slice.

## How to get to it (user POV)

Open the app on an Intel Mac on macOS 13 to 26.

## Driving it with scripts/drive

`intel-slice` runs the app with `arch -x86_64`, under Rosetta, and expects the shade at alpha 0.5.

## Gotchas

- Rosetta is not a real Intel Mac. Timing and GPU paths differ.
