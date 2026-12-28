# 1.2.0 release log

**27.1 submitted to App Review 2026-12-27 (Central), releases by itself on approval.** Release SHA `bbd780a`.

| Build | Deploy run | SHA | App Store Connect | What it is |
|---|---|---|---|---|
| 25.1 | 52186705001 (run 25) | `173ab1c` | VALID 2026-12-27 | PR #47: new Home, voice prints, Say more. Terracotta. |
| 26.1 | 52200391094 (run 26) | `c8df8c4` | VALID | PR #49: Astra's look. |
| 27.1 | 52227591488 (run 27) | `bbd780a` | VALID | PR #50: Astra's layout (Home, Record, Library) and the navy record-button icon. Tester notes in `what-to-test.txt`. |

Checked in CI on PR #49's head `3669535`: Build & XCTest and both screenshot jobs passed; 6.9" screens looked at (light on the head; dark and the largest text size on the commit before it).

PR #50's head `51250a9`: Build & XCTest and both screenshot jobs passed; 6.9" screens looked at, including dark and the largest text size. Sol was out of quota, so Sonnet reviewed it over three rounds and approved. Known limit: on an iPhone SE at the largest text size, the live words can almost disappear while a recording is paused.

Not checked: a real phone, real voices, VoiceOver by ear, the 6.5" screens by eye.

## Submission

- Hold gate: no open Apple request; Perry answered "Tried it, submit it" for 27.1 on 2026-12-27; not clinical; public repo, no billing prompt.
- ASC version `1afc62d2-0004-4de6-88f6-6d84d1846ed0`, build id `41aea4c9-b01f-416a-9205-3872d7d721a4`, AFTER_APPROVAL. Simulator self-test: n/a (the PR's UI tests cover it).
- What's New: `whats-new.txt`. Description gained "One thing comes back" and "Say more".
- Screenshots: six from CI run 52220001488 (`51250a9`, same tree as `bbd780a`), 6.9": home with Listen again, recorder, listening, Say more, filing, People. The five from 1.1.0 were removed from this version. The story page was left out because the tab bar covers a button in that shot.
- Review notes: read against PRs #45 to #50 and updated (`review-notes.txt`): new tabs, the daily card, Say more. No new permission or network request. The line about an attached screen recording now says it came with 1.1.0.
- Read-only check: `asc-check.txt`, no FAIL lines. App Privacy was not re-read in the console; nothing in this release changes it.
- Submission `52a6f9c5-65f9-45c4-8f77-49ac3ed5d6d4`, item `NTJhNmY5YzUtNjVmOS00NWM0LThmNzctNDlhYzNlZDVkNmQ0fDZ8ODk5MDgxNjc1`, this version only. WAITING_FOR_REVIEW 2026-12-28T05:43Z.
- Live: pending approval.
