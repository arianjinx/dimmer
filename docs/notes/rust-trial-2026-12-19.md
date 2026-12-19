# Rust trial, 19 December 2026: no clear win, dropped at the floor test

The question was whether a Rust build of Dimmer could beat the Swift one. Before porting the app, `scripts/floor` measured what each language costs at the floor: the same empty AppKit menubar app, written call for call in `scripts/floor.swift` and `apps/app-rs/src/bin/floor.rs`, packaged and signed alike, and run beside the packaged Dimmer.

A clear win for Rust was fixed before the first run: launch at least 10% under Swift's, footprint at most 5% over Swift's and under 20 MB, and idle CPU that rounds to 0.0%. Rust did not meet it, and the owner dropped the Rust port the same day. Dimmer stays in Swift.

None of the trial's code is on main. The tag `rust-trial-2026-12-19` keeps it: the shade model in Rust with its property tests, both empty apps and `scripts/floor`. To measure again, check out the tag on a Mac with cargo and run `scripts/floor`. The numbers below were measured at `ccef8e4`, two commits before the tag; the later commits changed one printed label and added this note.

## The numbers

One sitting on an Apple M4 with macOS 27.2.1, on mains power, load average 1.65 before the run. 7 runs for each app, alternated run by run, 10 s idle each. No compiler ran during the bench. Each value is the median of the 7 runs.

| | Swift floor | Rust floor | Dimmer |
|---|---|---|---|
| Launch to overlay, ms | 123.3 | 137.5 | 131.7 |
| Footprint, MB | 12.1 | 11.9 | 12.3 |
| Idle CPU, % | 0.015 | 0.013 | 0.013 |
| Binary, KB | 70 | 296 | 252 |

Every launch, in ms, in the order it ran:

- Swift floor: 446, 121, 102, 113, 142, 123, 140.
- Rust floor: 426, 137, 144, 122, 136, 136, 142.
- Dimmer: 399, 93, 109, 136, 132, 133, 128.

## What they say

- Launch: no measurable difference. Rust was faster in 2 of the 7 pairs. Without the first, cold run of each app, Rust's launches were 12.7 ms slower on average, and that gap varied by 16.4 ms from pair to pair, so 7 runs cannot tell the two apart. Rust is not faster, which is what the win rule asked.
- Memory and idle CPU: the same. The footprints are 0.2 MB apart.
- Binary: Rust is 4.2 times larger, 296 KB against 70 KB. The Swift app uses the Swift runtime that ships in macOS. The Rust app carries its standard library and the AppKit bindings inside the binary, and links only AppKit, Foundation, CoreFoundation, libobjc and libSystem.
- Dimmer sits at the floor. The whole app launches as fast as the empty Swift app, within the noise, and uses 0.2 MB more. So the launch time is spent in AppKit and the window server, not in Dimmer's own code. This is read from the numbers. No profile was taken.
- The empty app itself took 123 ms at the median, over the 100 ms bar. Only the best runs went under it: 102 ms for the empty Swift app and 93 ms for Dimmer.

## Not measured

- A second sitting. One sitting of 7 runs is a baseline, by GOAL.md's own rule of 6 interleaved pairs from fresh bundles.
- A launch through `open`. The bench starts each binary as a child process.
- Where the launch time goes. That needs launch marks in the app or a profile.
- A Rust build of the whole app. Only the empty app was built in Rust.

## When to ask again

A language change can only win back what the app's own code costs above the empty app. Here that is nothing that 7 runs can see. Ask again only if Dimmer grows heavy work of its own, or must run where the Swift runtime does not ship.
