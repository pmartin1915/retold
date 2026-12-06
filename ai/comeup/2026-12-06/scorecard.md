# comeup scorecard: Retold, 2026-12-06 (run 4)
Perry (11-09): "it worked mostly but was janky". Run 3 (11-10) already raised every dimension to 3 or 2. This pass found a smaller set of real roughness.

| Dimension | Before (S/K mean) | After | Notes |
|---|---|---|---|
| 1 Motion | 3 | 3 | unchanged; device check still owed |
| 2 State clarity | 2.8 | 3 | no dead transcript seeks; File it cannot double-fire |
| 3 Input robustness | 2.3 | 3 | playback keeps its place on interruption; typed names survive File it; period sheet focuses its field |
| 4 Accessibility | 3 | 3 | Bring back 44 pt; AX5 confirm bar lighter |
| 5 Visual system | 2.8 | 3 | first-run screen now on the paper canvas |
| 6 Performance | 2 | 2 | unmeasured (M7), unchanged |
| 7 Copy | 3 | 3 | no raw download error |
| 8 Layout resilience | 2.8 | 3 | AX5 confirm |

Shipped: PRs #41, #42, #43 (stacked; see report for CI). Rejected: R1. Deferred: R2, D1-D5 (in ai/IDEAS.md).
Harness: FlowTests.testFirstRunScreen (-RetoldFirstRun, DEBUG) captures check-first-run; the AX5 confirm shot already existed. Playback interruption and typed-name filing are not exercised by CI (device-only / no UI test); named gap.
Next: merge when CI is green, then 1.1.1 via /release-train retold.
