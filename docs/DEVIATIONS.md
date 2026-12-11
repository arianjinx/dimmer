# Deviations

Intended differences from a rule in GOAL.md, with the reason.

## R4 binary size counts two slices

`dist/Dimmer.app` is a universal binary, so Intel Macs on macOS 14 to 26 run it too. `scripts/bench` reports the size of the whole file, which holds an arm64 slice and an x86_64 slice. An Apple silicon Mac maps only the arm64 slice, so the arm64 slice is the number to compare with the 140 KB best, which was measured on an arm64-only build. `lipo -detailed_info dist/Dimmer.app/Contents/MacOS/Dimmer` prints each slice's size.

## The minimum stays macOS 14

`Signature.swift` calls `NSApp.activate()`, which needs macOS 14, and `SMAppService`, which needs macOS 13. That file must stay the same in every app, so Dimmer cannot go below macOS 14 until the shared standard changes.
