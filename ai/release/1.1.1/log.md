# Retold 1.1.1 release-train run log (submitted)

Run: 2026-12-06, perrypc. Perry's call: "TestFlight only, I check it first".

## Hold gate
1. Apple open request: none (ASC: no open review submissions).
2. Device check: Perry checked TestFlight 23.1 and said "authorized" (2026-12-06). Cleared.
3. Clinical diff: n/a (not clinical).
4. Money: retold is PUBLIC (free Actions). No billing prompt seen.

## Checklist
1. Live 1.1.0 (READY_FOR_SALE); new version 1.1.1, nothing in review.
2. Bump PR #44 (project.yml 1.1.0 -> 1.1.1), 3 checks green, merged c54e210.
3. Deploy run 47690699537 (number 23) on c54e210 = merged SHA; ASC build 04668006-47bb-4ff9-92a8-6241eeda0af1, build 23.1, VALID; What to Test 529 chars; internal group IN_BETA_TESTING.
3a. n/a (no Codemagic sim job; Build & Test and Listening harness green on the PR).
4. Version record f875ec17-8a17-4bd9-9fc6-33b63e6e1316 created, build 23.1 attached, What's New 529 chars. Screenshots unchanged (1.1.0 set); first-run screen changed visibly, flagged.
5. Live review notes (2757 chars) read; PRs #41-#43 add no permission, network call, account or paid flow: unchanged.
6. Age rating socialMedia=False (PASS).
7. releaseType AFTER_APPROVAL (PASS).
8. asc-check.txt: no FAIL lines.
9. Submit: review submission c9b7b2d1-fe77-47a7-8dc5-3488fd85e5c9, item YzliN2IyZDEtZmU3Ny00N2E3LThkYzUtMzQ4OGZkODVlNWM5fDZ8ODk3MDM4MjQ4 (version f875ec17 only, re-read before submit). submitted:true at 2026-12-06T19:39:45Z.
10. Confirmed WAITING_FOR_REVIEW, AFTER_APPROVAL, build 23.1 (asc-check.txt).
11. STATE updated.
12. Live: pending approval; Store Watch confirms.
