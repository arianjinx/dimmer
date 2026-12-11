# LOOP: one hill-climb iteration

pstack's poteto-mode Hillclimb runs this loop. Repeat until every rung in GOAL.md is at its frontier, or what is left waits for the owner.

1. **Measure.** `git pull --rebase`, then `scripts/score --no-gate > /tmp/score-dimmer.json`. That measures R1 and R2 in a few seconds. Add `--bench` for R3 to R5: it dims the screen for about two minutes, so run it on an idle Mac and never beside a build. `--all` lists every failing case, not only the first. Compare with the last lines of FRONTIER.jsonl.
2. **Pick the lowest rung below its frontier.** Work on the `first_fail` the score names. Skip what FRONTIER.jsonl already rejected, unless you have a new reason.
3. **Find the cause, not the symptom.** For R1, read the rule in GOAL.md and `Sources/ShadeCore/Shade.swift`. For R2, read `scripts/bundle.sh`. For R3, read `Sources/Dimmer/Overlays.swift`. For R4 and R5, start at the `hot_spot` the score prints. Do not guess.
4. **Prove it with a check that fails before and passes after.** For R1, a property test in the `Properties` suite named as GOAL.md says, over generated inputs from a fixed seed. Make it fail first by breaking the rule on purpose, then restore the code. A test that restates the code does not count. Do not edit `scripts/score` to raise a number.
5. **Gate.** `scripts/verify.sh` passes. Never silence a check or weaken a test: change the code until it passes.
6. **Prove it went up.** Score again. If any rung went down, revert. A speed claim needs the interleaved measurement in FRONTIER.md.
7. **Record and push.** Append one line to FRONTIER.jsonl and update the table in FRONTIER.md. Commit as `type(scope): summary`, then the cause, the commands and the numbers, then `Score: R1 0/5 -> 1/5`. Then `git pull --rebase && scripts/verify.sh && git push` to main. The pre-push hook runs `scripts/verify.sh` again.

Log a rejected attempt too, with `"accepted": false` and the numbers, so no one retries it.

## Working beside other agents

- One agent climbs this repo at a time. It is small, and R3 to R5 need the screen to themselves.
- Work in your own git worktree. Rebase before every push. On a conflict in someone else's change, keep theirs and redo yours on top.
- Keep slices small and push often. End every session with nothing uncommitted and nothing unpushed.
