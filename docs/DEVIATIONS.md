# Deviations

Intended differences from a rule in GOAL.md, with the reason.

## Apple silicon only

`dist/Dimmer.app` holds an arm64 binary and no Intel slice. A universal build ran, but its only check ran the Intel slice under Rosetta, and on macOS 26 and later each Rosetta launch makes macOS warn that Intel apps stop working in macOS 28. Intel Macs top out at macOS 26, and Dimmer runs only on the owner's Apple silicon Mac. To bring Intel back, add `--arch x86_64` to `scripts/bundle.sh` and test it on an Intel Mac, not under Rosetta.

## The minimum is macOS 13, not 11

`Signature.swift` calls `SMAppService` for Start at Login, which needs macOS 13. That file must stay the same in every app, so Dimmer cannot go below macOS 13 until the shared standard changes. Its other macOS 14 call, `NSApp.activate()`, resolves to the shadow in `apps/app/Sources/Dimmer/Compatibility.swift`, which sends the same message on macOS 14 and later.

## R5's 11.6 MB floor is an unbundled binary

On macOS 27.2 on an Apple M4, an empty status-item app with one overlay window uses about 12.5 MB as a bare executable and about 13.4 MB once packaged as an .app with the same Info.plist, because a packaged app checks in with LaunchServices. Dimmer always runs packaged, so the packaged floor is the one to compare with. The meter still divides by 11.6 MB until the lead changes it in a commit of its own.
