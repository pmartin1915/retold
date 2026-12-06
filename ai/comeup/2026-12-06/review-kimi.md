All evidence gathered. Here is the QA report.

# Retold comeup QA — 2026-12-06 (run 4)

Basis: `ai/comeup/2026-12-06/shots/asc/*.png`, `shots/ui/*.png` (incl. dark + AX5), and full reads of `Retold/Screens`, `Retold/Design`, `Retold/Copy`, `Retold/Playback`, `Retold/RetoldApp.swift`, `Retold/Questions/QuestionDeck.swift`. Prior deferred items (C3 canPlay stat, C18/C21 main-actor work, C23 raw start-failure detail, AX5 "suggested" hyphenation, demo volatile-only screenshot 02) are NOT re-reported; evidence unchanged.

## Score table (0-4)

| # | Dimension | Score | Note |
|---|---|---|---|
| 1 | Motion / fluidity | 3 | Tokens, gated fades, ring morph all hold; one unbounded breathing loop remains |
| 2 | State clarity | 3 | Capsule, placeholder rows, Filed pill all good; Stop ring mislabels two phases |
| 3 | Input robustness | 2 | Recording path is solid; PLAYBACK has no interruption/route handling and loses position |
| 4 | Accessibility | 3 | Strong coverage; one sub-44pt button and frozen nav-title scaling remain |
| 5 | Visual system | 3 | Paper/canvas system is cohesive; FirstRun screen is off-system, unfiled rows read unfinished |
| 6 | Performance | 2 | Deferred main-actor items stand; new per-render relationship scans in rows |
| 7 | Copy | 3 | AppCopy discipline is real; one new raw-error surface and straight quotes in a template |
| 8 | Layout resilience | 3 | AX5 + dark checks pass; only the already-deferred hyphenation shows |

## Findings

FINDING 1 | 3 input robustness | should | Retold/Playback/AudioPlayback.swift:139 | `self.stop()` | The 250 ms update loop treats any `!player.isPlaying` as end-of-file and calls `stop()`, which zeroes `currentTime` and unloads the player — a phone call, Siri, or alarm during playback silently loses the listener's position, and there is no `AVAudioSession.interruptionNotification` or route-change handling (headphone unplug keeps playing on speaker). Observe both notifications: pause and keep position on interruption, pause on unplug, and only `stop()` on true end-of-file.

FINDING 2 | 5 visual system | should | Retold/Screens/FirstRunView.swift:15 | `VStack(spacing: 20)` | The first screen a new user ever sees is off-system: default fonts, plain buttons, magic-number spacing, no mark, no `paperPage()`, while line 3's own comment ("R7 replaces this screen") never happened. Give it the LaunchView mark, serif headline, canvas background, and the `micAllow` button as a `.primaryAction()` in thumb reach.

FINDING 3 | 4 accessibility | should | Retold/Screens/SetAsideView.swift:25 | `Button(AppCopy.bringBack) {` | "Bring back" is a bare borderless text button with no `minWidth/minHeight: 44` frame or `contentShape` — the exact fix run 2 applied to OfferRow ("44 pt tap height") never reached this screen. Add `.frame(minHeight: 44).contentShape(Rectangle())` to the label.

FINDING 4 | 7 copy | should | Retold/Screens/BetterTranscriptsSection.swift:40 | `Text(AppCopy.whisperFailed + detail)` | The whisper pass (new since run 3's deferral of C23) reintroduces the raw-error pattern: a technical `detail` string is concatenated straight into user copy in Settings. Show `AppCopy.whisperFailed` alone (it already says what to do) and log the detail to Diagnostics instead.

FINDING 5 | 2 state clarity | polish | Retold/Screens/RecorderView.swift:110 | `RecordRing(glyph: ringGlyph, label: AppCopy.stopButton)` | The ring's visible and VoiceOver label is "Stop" in every phase, including `.starting` (a dot that does nothing yet) and `.stopping` (a disabled spinner), so VoiceOver users hear "Stop, dimmed" with no state word on the control itself. Pass a phase-appropriate label (`startingLabel`/`savingLabel`) so the button names its state when the action is unavailable.

FINDING 6 | 3 input robustness | polish | Retold/Screens/PeriodsView.swift:78 | `TextField(AppCopy.newPeriodPlaceholder, text: $text)` | The add/rename sheet opens with no keyboard and no `@FocusState`, costing every user an extra tap on the sheet's only field. Add a `@FocusState` and set it true on appear (the same pattern ConfirmView already uses for `titleFocused`).

FINDING 7 | 4 accessibility | polish | Retold/RetoldApp.swift:15 | `// shortcut: sizes are read once at launch, so a Dynamic Type change applies on next launch;` | The serif `UINavigationBar.appearance()` fonts are frozen at launch, so a user who changes text size mid-session sees every list scale except the page titles. Scale via `UIFontMetrics(forTextStyle:)` or observe `UIContentSizeCategory.didChangeNotification` and re-apply.

FINDING 8 | 7 copy | polish | Retold/Questions/QuestionDeck.swift:35 | `pattern: "You said '{slot}' \u{2014} roughly what year would that be?"` | The user's own words are wrapped in straight ASCII quotes here while the story page sets quotes typographically (`\u{201C}` at EpisodeView.swift:86); visible as `'the summer I turned nine'` in shot 03-confirm. Use `\u{2018}`/`\u{2019}` (this is quotes specifically — run 3's C24 rejection covered only dashes/ellipses, which are indeed correct in source).

FINDING 9 | 5 visual system | polish | Retold/Screens/HomeView.swift:292 | `Text(capture.createdAt.formatted(date: .abbreviated, time: .shortened))` | An unfiled capture's headline is a raw timestamp in primary text ("Nov 16, 2026 at 6:30PM", shot 01), so the newest, most actionable row on Home looks less finished than the serif story titles beneath it. Lead with the transcript excerpt (or "Unfiled recording" eyebrow + excerpt) and demote the timestamp to the secondary line.

FINDING 10 | 6 performance | polish | Retold/Screens/HomeView.swift:398 | `episode.captures.min { (a: Capture, b: Capture) -> Bool in` | `EpisodeRow.firstCapture` re-faults and re-min-sorts the SwiftData relationship on every body evaluation of every row (sibling of deferred C3's per-row file stat). Compute it once when the section's rows are built, or store the first-capture id on the episode.

FINDING 11 | 1 motion | polish | Retold/Screens/ConfirmView.swift:759 | `withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { dim = true }` | The placeholder's breathing loop runs forever with no repetition cap while the model thinks, and the Reduce Motion check happens only once in `onAppear`, so toggling the setting mid-load leaves it animating. Cap the repeats (or use a `.symbolEffect`-style bounded effect) and read `reduceMotion` at render time rather than once.

## Candidate features worth borrowing from the veteran apps

Note: BoardBound is React Native/Expo and burn-wizard is React/Tauri — patterns to re-implement, not code to copy. BoardBound's skeleton (`components/ui/Skeleton.tsx`) is intentionally NOT listed: Retold already shipped its own `ConfirmPlaceholder` skeleton in run 3, and V4/V6 were declined in run 2.

1. **Accessible first-run coach tour ("TodayTour")** — a 3-card Record / Transcribe / File walkthrough with careful VoiceOver behavior: focus moves to each step title only on user-driven advances, and dismissal is persisted before hiding so a failed write can't strand the tour. Evidence: `C:/Users/perry/DevProjects/BoardBound/boardbound/components/dashboard/TodayTour.tsx:79` — `// Persist first, then hide; a failed write must not leave the tour stuck.` Pairs naturally with Finding 2's FirstRun rebuild for an older audience.

2. **A CI meta-test that enforces Reduce Motion coverage** — BoardBound has a repo-level test that fails the build if any animation is added without honoring reduced motion; Retold's run-3/4 motion is well gated today, but every gate is hand-applied (`reduceMotion ? nil : ...` appears 10+ times) with nothing preventing the next regression. Evidence: `C:/Users/perry/DevProjects/BoardBound/boardbound/lib/utils/__tests__/reduced-motion-usage.test.ts` (with `components/ui/StaggeredEntrance.tsx:36` showing the gate pattern it protects). A lint-style unit test over the Swift sources (or a single `Motion.animation(_:)` token wrapper that reads the environment) would lock the pattern in.

To resume this session: kimi -r c4bfb43f-f2da-4934-9ceb-cb261ab69221
