# Deviations

Intended differences from a rule in GOAL.md, with the reason.

## R4 binary size counts two slices

`dist/Dimmer.app` is a universal binary, so Intel Macs on macOS 14 to 26 run it too. `scripts/bench` reports the size of the whole file, which holds an arm64 slice and an x86_64 slice. An Apple silicon Mac maps only the arm64 slice, so the arm64 slice is the number to compare with the 140 KB best, which was measured on an arm64-only build. `lipo -detailed_info dist/Dimmer.app/Contents/MacOS/Dimmer` prints each slice's size.

## The minimum is macOS 13, not 11

`Signature.swift` calls `SMAppService` for Start at Login, which needs macOS 13. That file must stay the same in every app, so Dimmer cannot go below macOS 13 until the shared standard changes. Its other macOS 14 call, `NSApp.activate()`, resolves to the shadow in `apps/app/Sources/Dimmer/Compatibility.swift`, which sends the same message on macOS 14 and later.

## R5's 11.6 MB floor is an unbundled binary

On macOS 27.2 on an Apple M4, an empty status-item app with one overlay window uses about 12.5 MB as a bare executable and about 13.4 MB once packaged as an .app with the same Info.plist, because a packaged app checks in with LaunchServices. Dimmer always runs packaged, so the packaged floor is the one to compare with. The meter still divides by 11.6 MB until the lead changes it in a commit of its own.
