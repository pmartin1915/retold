# 1.2.0 release log

TestFlight only. Not submitted to App Review.

| Build | Deploy run | SHA | App Store Connect | What it is |
|---|---|---|---|---|
| 25.1 | 52186705001 (run 25) | `173ab1c` | VALID 2026-12-27 | PR #47: new Home, voice prints, Say more. Terracotta. |
| 26.1 | 52200391094 (run 26) | `c8df8c4` | VALID | PR #49: Astra's look. |
| 27.1 | 52227591488 (run 27) | `bbd780a` | uploading 2026-12-27 | PR #50: Astra's layout (Home, Record, Library) and the navy record-button icon. Tester notes in `what-to-test.txt`. |

Checked in CI on PR #49's head `3669535`: Build & XCTest and both screenshot jobs passed; 6.9" screens looked at (light on the head; dark and the largest text size on the commit before it).

PR #50's head `51250a9`: Build & XCTest and both screenshot jobs passed; 6.9" screens looked at, including dark and the largest text size. Sol was out of quota, so Sonnet reviewed it over three rounds and approved. Known limit: on an iPhone SE at the largest text size, the live words can almost disappear while a recording is paused.

Not checked: a real phone, real voices, VoiceOver by ear, the 6.5" screens by eye.

Before a release: Perry's look on a phone, new App Store screenshots.
