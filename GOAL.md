# Goal: Dimmer never dims wrong, never locks a person out, and costs no more than an empty AppKit menubar app

Dimmer climbs a ladder with pstack's poteto-mode Hillclimb. Each rung has a number from `scripts/score`, and a frontier that something real already reached: the model's own rules, the menubar standard in `Signature.swift`, the best numbers Dimmer itself has measured, and the cost of an empty AppKit status-item app. A rung counts only on a commit where `scripts/verify.sh` passes.

| Rung | Name | Law | Score (higher is better) | Baseline | Frontier |
|---|---|---|---|---|---|
| R0 | Gate | All three | `scripts/verify.sh` passes: tests, a release build, and no secret, home path or agent in a commit | yes | yes |
| R1 | Rules | Never wrong | rules of the shade model held by a seeded property test in the `Properties` suite, of the 5 below | 0/5 | 5/5 |
| R2 | Package | Never wrong | checks the packaged `dist/Dimmer.app` passes: it builds, its signature verifies, bundle id `me.arianpradana.dimmer`, no Dock icon, version from `package.json`, the minimum macOS that `apps/app/Package.swift` targets | 6/6 | 6/6 |
| R3 | Overlay | Never wrong | `--bench`: at 50% the overlay is on screen within 5 s, and at full brightness no overlay window stays on screen | 2/2 | 2/2 |
| R4 | Speed | Never slow | `--bench`: numbers at or under the best Dimmer has measured: launch to overlay 150 ms, footprint 12.5 MB, idle CPU 0.23 ms a second, binary 140 KB | 1/4 | 4/4 |
| R5 | Memory | Never slow | `--bench`: the empty AppKit status-item app's 11.6 MB as a share of Dimmer's footprint, with the profile's `hot_spot` | 87% | 100% |
| R7 | Floor | Never slow | `--bench`: physical footprint in MB, the same reading as R5; it passes under 20 MB | 12.5 MB at 2be40e7 | under 20 MB, the floor every menu bar app holds |
| R6 | Taste | A person | the owner signs off on the menu, the settings window and how dimming feels | manual | the owner's yes |

The baseline is commit `edd92e5`, 2026-12-11, on an Apple M4 with 10 cores. R3 to R5 came from `scripts/score --bench` at 5 runs of 20 s idle; R2 rebuilds the app first. The installed Dimmer was running beside the bench copy during the baseline, so the next speed step rules that out first.

Every rung serves one of three laws: the code is never wrong, never leaks, and is never slow. Framework, language, architecture and infrastructure are free choices made for those laws. Change any of them when it moves a rung and no law breaks.

Climb in order: a rung above an unmet one does not count. Speed rungs start after every correctness rung reaches its frontier. R6 is a person, not a model: agents stop at R7.

## The model's rules (R1)

Each rule is one `@Test` in a `@Suite struct Properties` under `apps/app/Tests/ShadeCoreTests/`, named exactly as below. It checks the rule over many generated inputs from a fixed seed, not one example.

1. `brightness stays in range`: after any sequence of set, brighter, dimmer and toggle, brightness is between 10% and 100%. Below 10% a person can be locked out of the screen.
2. `alpha follows brightness`: the overlay alpha is 1 minus brightness when the shade is on and 0 when it is off, so it never passes 90%.
3. `steps move one way`: brighter never lowers brightness and dimmer never raises it.
4. `steps reach the ends`: from any brightness, `steps` brighter presses reach 100% and `steps` dimmer presses reach 10%, for every step count in `Shade.stepChoices`.
5. `keys turn the shade on`: brighter or dimmer always leaves the shade on, and toggle flips it without changing brightness.

## Measuring

- `scripts/score --no-gate` measures R1 and R2 in a few seconds. `--bench` adds R3 to R5 and R7: it dims the screen for about two minutes, so run it on an idle Mac, never beside a build. `--all` lists every failing case, not only the first.
- R3 to R5 and R7 need the screen to themselves, so one agent climbs this repo at a time.
- A speed claim needs at least 6 interleaved pairs through `scripts/bench`, each from a fresh `scripts/bundle.sh` of the same commit. One `scripts/score --bench` run is a baseline, not a claim that a change is faster.
- Where to look: for R1, the rule above and `apps/app/Sources/ShadeCore/Shade.swift`. For R2, `scripts/bundle.sh`. For R3, `apps/app/Sources/Dimmer/Overlays.swift`. For R4 and R5, the `hot_spot` the score prints.
- An R1 test must fail first: break the rule on purpose, watch the test fail, then restore the code. A test that restates the code does not count.
- Never edit `scripts/score` to raise a number.

## Sources of truth

In order of trust:

1. What the shade model and the packaged app actually do, measured by `scripts/score`.
2. `Signature.swift`, the menubar standard shared by the maker's menubar apps. It stays byte-identical across them; change it only together with the others.
3. The README and `AGENTS.md`.

Every intended difference from a rule here goes in `docs/DEVIATIONS.md`, with the reason.

## Out of scope

- A notarized build for other Macs. It needs a Developer ID, which is the owner's call.
- Signing, uploading or publishing the app anywhere.
- Changing `Signature.swift` on its own, without the other menubar apps.

## Direction for the maker's menu bar apps

This app is one of the maker's menu bar apps, which share a signature, a brand and a Swift guideline. The owner set their direction on 17 December 2026:

- The next apps, in this order: a menu bar organizer, a window manager, a keep-awake app, and an audio device switcher that keeps the preferred microphone, speakers and alert-sound device selected when another device connects or takes over. Never name or hint at an app any of them was inspired by.
- Agents study a closed app with REA (morluto/rea) and may decompile it to learn how a feature works. They write every line themselves, copy no code or assets, and stop when the app's licence forbids looking inside it. An open-source app is read from its source instead.
- Every app, this one included, aims at two speed bars: it beats the app it replaces, side by side on the same Mac, and it starts in under 100 ms and idles under 20 MB with 0% CPU. A benchmark run stays quick.
- Every app ships free, signed and notarized, on GitHub Releases.
