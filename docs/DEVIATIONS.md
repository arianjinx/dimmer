# Deviations

Intended differences from a rule in GOAL.md, with the reason.

## R4 binary size counts two slices

`dist/Dimmer.app` is a universal binary, so Intel Macs on macOS 14 to 26 run it too. `scripts/bench` reports the size of the whole file, which holds an arm64 slice and an x86_64 slice. An Apple silicon Mac maps only the arm64 slice, so the arm64 slice is the number to compare with the 140 KB best, which was measured on an arm64-only build. `lipo -detailed_info dist/Dimmer.app/Contents/MacOS/Dimmer` prints each slice's size.

## The minimum is macOS 13, not 11

`Signature.swift` calls `SMAppService` for Start at Login, which needs macOS 13. That file must stay the same in every app, so Dimmer cannot go below macOS 13 until the shared standard changes. Its other macOS 14 call, `NSApp.activate()`, resolves to the shadow in `apps/app/Sources/Dimmer/Compatibility.swift`, which sends the same message on macOS 14 and later.
