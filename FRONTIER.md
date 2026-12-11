# Frontier

The current score for each rung, then the evidence for every step, newest first. FRONTIER.jsonl holds the same steps as one JSON line each, including rejected attempts.

| Rung | Name | Score | Frontier | Commit |
| ---- | ---- | ----- | -------- | ------ |
| R0 | Gate | yes | yes | edd92e5 |
| R1 | Rules | 0/5 | 5/5 | edd92e5 |
| R2 | Package | 6/6 | 6/6 | edd92e5 |
| R3 | Overlay | 2/2 | 2/2 | edd92e5 |
| R4 | Speed | 1/4 (launch 145 ms, footprint 13.3 MB, idle CPU 4.45 ms/s, binary 161 KB) | 4/4 | edd92e5 |
| R5 | Memory | 87% (13.3 MB against the 11.6 MB floor, hot spot `__workq_kernreturn` 71%) | 100% | edd92e5 |
| R6 | Taste | manual | the owner's yes | none |

The commit column is the product commit the numbers were measured against. The scaffold adds the meter on top of that tree and changes no product code.

## Speed method

A speed number counts only when measured this way:

- Same machine, idle host, nothing else dimming the screen, each run from a fresh `scripts/bundle.sh` of the same commit.
- Baseline and candidate run interleaved (A B, B A, A B, and so on), at least 6 pairs, each pair through `scripts/bench`. One `scripts/score --bench` run is a baseline, not a claim that a change is faster.
- Report the median and a paired 95% confidence interval for the change. Accept only if the whole interval is a gain and no other rung drops.
- Record the exact command, both commits, and the hardware.

## Evidence

### 2026-12-11: baseline

`scripts/score --no-gate --bench` at 5 runs of 20 s idle, on an Apple M4 with 10 cores, at `edd92e5` with the scaffold on top. The gate passed separately.

- R1 0/5: no property test exists yet; the five example tests in `ShadeTests.swift` stay.
- R4 1/4: only launch beats the best Dimmer measured (145 ms against 150). Idle CPU is about 19 times its best, 4.45 ms a second against 0.23. The installed Dimmer was running beside the bench copy, which the next speed step should rule out first.
