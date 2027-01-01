# STATE: retold (NOW)

**Updated 2026-12-28.** Keep this to one screen. Update it in the same commit as any change of state, and replace lines rather than appending dated entries. Older state is in `ai/archive/STATE-through-2026-10-04.md`; handoffs older than two weeks are in `ai/archive/` (none in `ai/`; this repo keeps handoffs in `docs/`, newest `docs/HANDOFF-2026-10-04-r7b-merged-device-sitting-next.md`).

## Critical path
**2026-12-28: 1.3.0 (28.1, release SHA `46de1c1`) is on TestFlight, not submitted.** It adds a Background choice, Cream or White (PR #51). It waits for Perry to try it and for 1.2.0 to finish review. A crash found on the way is fixed and is not in 1.2.0: `ai/release/1.3.0/log.md`.

**2026-12-27: 1.2.0 (27.1, release SHA `bbd780a`) is submitted: WAITING_FOR_REVIEW, releases by itself on approval.** Perry tried it and said submit. Log: `ai/release/1.2.0/log.md`.

**2026-12-27, later: Astra's layout is on main too (PR #50, `bbd780a`), with build 27.1 for TestFlight.** Perry preferred Astra's layout as well as the look, and ruled terracotta out for Retold. Three tabs: Home, Record, Library (`MainTabs`, `LibraryView`); this replaces the life line and the layout described below. New icon and mark: the record button in the lines, on navy, from `brand/marks/apps/retold.svg` and `retold-small.svg`; colours recorded in brand `BRAND.md`.

**2026-12-27: 1.2.0 is on TestFlight. Its work began in PR #47** (branch `improve/5.6-2026-12-27`, contains PR #45). Three demos of the premise were built outside the repo; Perry picked the blend for Home and said yes to voice prints. In it: Home asks "What comes to mind?", brings back one old recording or question a day (`ReturnPicker`, `ReturnCard`, `ListenView`), and draws the periods on one line (`LifeRail`); a print per recording drawn from its loudness (`VoicePrint`); Say more, a question about words the user picks (`ThreadQuestion`, `ThreadView`); a person's page shows the lines where their name was said; 14 more questions; delete and kept drafts in the filing sheet; plain wording when a call holds the microphone. No data model change. PRs #47, #48 and #49 are merged. #49 is Astra's look, Perry's pick, with the same layout: navy, cream and red, twisting ribbon prints, a navy listening card, Record in the lines at the top of Home. **1.2.0 build 26.1 is on TestFlight (deploy run 26, `c8df8c4`), not submitted**; log and what is left: `ai/release/1.2.0/log.md`. Next: Perry's look on a phone.

**2026-12-06: 1.1.0 (build 22.1, release SHA `48516dd`) is LIVE** (App Store lookup: released 2026-11-30). **1.1.1 is LIVE** (READY_FOR_SALE, released 2026-12-07, verified (ASC API 2026-12-07); submitted 2026-12-06, auto-release): build 23.1 (deploy run 23, release SHA `c54e210`, includes comeup run 4 PRs #41-#43 and bump PR #44), submission `c9b7b2d1`, version `f875ec17`. Perry phone-checked and said go (2026-12-06). What's New in `ai/release/1.1.1/whats-new.txt`; screenshots are the 1.1.0 set (the first-run screen changed visibly, not in the five). Run log `ai/release/1.1.1/log.md`. Next round picks (Perry 2026-12-06): save-status pill, resume card, coach tour (`ai/comeup/2026-12-06/adjudication.md`).

**2026-11-16: 1.1.0 engine is on main (PR #40, `48516dd`; spec `docs/WHISPER-PASS-SPEC.md`).** Live text is Apple `fast`. After Stop, when the user has downloaded the model, a Whisper turbo pass over the saved audio makes the kept transcript. Apple's transcript is kept on any fallback (error, short result, timeout, low memory, corrections, model deleted, 2 attempts). The model is offered, not forced: a one-time Home prompt, a Wi-Fi-only download, and a Settings row (Better transcripts) to download or delete it. Sol (Codex pmartin18551998) reviewed it in two rounds, and every high and medium was fixed. PR #37 (listen hardening) merged first (`abf6cf7`). TestFlight build 1.1.0 (22.1) uploaded by deploy run 22 (`48516dd`). **Perry chose to try the TestFlight build before submitting.** After his go, run `/release-train retold` for 1.1.0. Never submit the parked 1.0 (14.1). The engine numbers are in PR #37 comment 6924576219.

**2026-11-12 (Perry): listening hardening first, then ship 1.1.0 to the App Store.** Lane `retold-listen` (worktree `../retold-listen`, branch `listen/hardening`, brief dev-ops `boss/2026-11-12/retold-listen.md`) diagnoses the three device symptoms, builds a CI transcription harness (fixtures -> WER, dropped stretches, latency), fixes, gets Sol review, and reports to the boss; the boss merges, uploads, and submits once Perry confirms. Before that: **PARKED 2026-11-10 (Perry): 1.0 will not be filed.** He could not file it, and on device the transcription misheard words, dropped chunks of speech, and lagged. Next step is a redesign + transcription-quality lane, started once the other ship-wave apps (Tellfolk, BoardBound, Burn Wizard) are uploaded and done. ASC 1.0 (build 14.1) stays READY_FOR_REVIEW and unsubmitted; 1.1.0 build 15.1 is on TestFlight. The engine is already iOS 26 `SpeechTranscriber` (`Retold/Capture/Device/SpeechModules.swift`), so the lane tunes it (file re-pass over saved audio, custom vocabulary via the analysis context, the 1.1 corrections UI from IDEAS 2026-10-04) rather than swapping engines.

1.1 work on main: comeup run 2 (#26-#31, 2026-11-09) and run 3 (#33, #35, 2026-11-11: recorder capsule + record ring, cheap live text, serif for the user's words, story/confirm/Home redesign, dark-mode CI capture). **1.1.0 build 16.1 (deploy run 16, main `bc11052`) uploaded to TestFlight 2026-11-11**; no submission. Scorecards: `ai/comeup/2026-11-09/`, `ai/comeup/2026-11-10/`.

## Waiting on Perry
1. Try 1.3.0 on TestFlight (Settings, Background, White) and say whether it can go to App Review once 1.2.0 is live. **Perry, sweep 2026-12-29-a: will try 1.3.0 on TestFlight this week and answer in a session.**

## Hard dates
- 2026-10-16: StoryCue submit (frees Perry's device time).
- 2027-03-14: distribution cert "Perry Martin (Distribution)" expires (shared with StoryCue; identity in the storycue `.p12`).

## Traps
- App name: bare "Retold" is taken on the App Store; ASC record is "Retold: Memory Journal" (Apple ID `6819052835`, SKU `retold`, bundle `dev.pmartin1915.retold`). The submit kit proposes `Retold: Life Stories, Spoken`.
- Two-profile deploy: widget extension `dev.pmartin1915.retold.controls`, profile "Retold Controls AppStore", secret `PROVISIONING_PROFILE_CONTROLS` (8 secrets total; `93abf4d`). App Review needs CFBundleIconName and a real 1024 icon. The icon comes from `brand/marks/apps/retold.svg` (see `design/icon/README.md`); the old brown R is kept for other branding.
- Rule 1 (never rewrite the user's words): sealing is by fileprivate init (R4.5/R5 specs). Never widen access levels. A @MainActor XCTestCase must not override setUp/tearDown; non-isolated ones use `setUpWithError()`.
- Executors: the low-memory reaper kills shells but not the `kimi.exe` they started (check `Get-Process kimi*` before touching a worktree). Kimi has no shell and this machine has no Xcode, so CI is the first compile; budget 2-3 rounds. Never buy paid extra usage when Kimi or Sol 403 (Money Rule).
- CI is on a public repo (free minutes). Code reaches main only through a green PR; docs/state commits go straight to main. `build.yml` is PR-only; `deploy.yml` is `workflow_dispatch`/tag only. Remote branch `r1-impl` is stale and not ours.

## Where things live
- Plan and governing order: `docs/PLAN.md`; cross-app `../storycue/docs/STRATEGY-2026-09-22.md`.
- Specs: `docs/R1-DATAMODEL-SPEC.md` through `docs/R7C-SPEC.md` (R6 is `docs/R6-RECORDER-SPEC.md`); reviews and Sol audits in `docs/reviews/`; research in `docs/research/`.
- Ideas (append-only, deferred items from every audit): `ai/IDEAS.md`.
- Source: `Retold/`, `RetoldControls/`, `RetoldTests/`; build config `project.yml`, `.github/workflows/`.
- Merge history R1-R7c is in `git log` (PRs #1-#13; R5 `f5ff27f`, R6a `4a5bc1d`, R6b `93abf4d` + `16baf93`, R7a `85e43e0`, R7b `47d5edd`, R7c `ced7c7a`).
