# 1.3.0 release log

**28.1 is on TestFlight (2026-12-28). Not submitted: it waits for Perry to try it, and for 1.2.0 to finish review.** Release SHA `46de1c1`.

| Build | Deploy run | SHA | App Store Connect | What it is |
|---|---|---|---|---|
| 28.1 | 52249480018 (run 28) | `46de1c1` | VALID, in internal testing, build id `d8d191c1-a6bb-4a1f-83e9-cbfa948b6dd7` | PR #51: Settings, Background: Cream (the default) or White `#FDFCF9`. Dark mode follows the phone. |

CI on the PR head `dbcbd85`: Build & XCTest, both screenshot jobs and the listening harness passed. The 6.5" screens were looked at (Home, recorder, story and Settings in White; Settings in Cream; Home in dark). Sonnet reviewed the change; the later move into `AppRoot` followed that review and was not reviewed again.

## The crash found on the way

`@AppStorage` in the `App` struct made SwiftUI run the scene closure again on its render thread, and the main-actor check there stopped the app when Finish filing was tapped. All changing state now lives in the `AppRoot` view. Do not put `@AppStorage` or other changing state back in `RetoldApp`.

Forty launches, each tapping Finish filing, on two phone sizes (test-only branches, since deleted):

| Code | Crashes | Run |
|---|---|---|
| 1.2.0 as submitted (`bbd780a`) | 0 of 80 | 52249720034 |
| 1.3.0 before the fix (`83da81e`) | 39 of 80 | 52249729127 |
| 1.3.0 as built (`dbcbd85`, same tree as `46de1c1`) | 0 of 16, `testResumeLaunchesStayUp` | 52244294704 |

Known limit: the opening screen is cream for a moment even when White is chosen, because iOS fixes it at build time.
Not checked: a real phone.
