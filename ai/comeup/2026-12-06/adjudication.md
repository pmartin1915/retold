# comeup adjudication: Retold, 2026-12-06 (run 4)
Reviewers held: Sonnet [x]  Kimi [x] (review-kimi.md)  Sol [x] via pal clink codex, account pmartin18551998 (review in this session's transcript; summary below). Screens were viewed by Sonnet, Sol and Opus; Kimi viewed some.

| ID | Dim | Finding | Said by | Verified | Verdict | PR |
|---|---|---|---|---|---|---|
| A1 | 5 | First-run mic screen is bare stock UI (FirstRunView.swift) | S K | yes | accepted | #41 |
| A2 | 3 | File it not single-flight; second tap raises Save failed over a good save | S | yes (file() sync, dismiss async) | accepted | #41 |
| A3 | 8/4 | AX5 confirm bar: persistent 3-line hint + button covers a third | S O(Sol) | yes (check-ax5-confirm.png) | accepted: hint only while unavailable at AX sizes | #41 |
| A4 | 3 | Playback resets position on a call/unplug; loop treats any stop as end | K | yes (AudioPlayback.swift loop) | accepted | #42 |
| A5 | 4 | Bring back button under 44 pt | K | yes | accepted | #42 |
| A6 | 7 | Whisper failure appends raw error detail | K O(Sol) | yes | accepted (detail dropped, copy says what to do) | #42 |
| A7 | 3 | Period sheet does not focus its field | K | yes | accepted | #42 |
| A8 | 3 | Typed person/place name dropped by File it unless Return pressed | Sol only | yes (ConfirmView.swift onSubmit only) | accepted: committed in file() | #43 |
| A9 | 2 | Transcript seek taps live when audio is missing | Sol | yes | accepted | #43 |
| R1 | 1 | Skeleton strings and pulse outside tokens | S K | yes | rejected: text is redacted and accessibility-hidden; the pulse is a placeholder | - |
| R2 | 7 | Straight quotes in QuestionDeck pattern | K | yes | deferred: touches question templates with tests | IDEAS |
| D1 | 2 | Draft lost on Cancel/swipe-dismiss | Sol | not checked in code | deferred (design call) | IDEAS |
| D2 | 2 | Playback failure line only on the story page, not Home rows | Sol | not checked | deferred | IDEAS |
| D3 | 3 | No way to cancel a queued Whisper download | Sol | not checked | deferred | IDEAS |
| D4 | 3 | No discard for accidental recording | S | n/a | deferred | IDEAS |
| D5 | 1 | Clock phase, current transcript line highlight, unfiled row headline, Whisper offer vs Filed pill, Stop ring state label, selected trait on follow-ups, export two taps | S K Sol | partly | deferred | IDEAS |

Veteran features (reviewers propose; Perry picks): save-status pill (BoardBound SaveStatusPill.tsx:8), resume card for unfiled recordings (BoardBound app/exam/index.tsx:259), first-run coach tour (TodayTour.tsx:79), Reduce Motion coverage test. Not put to Perry in this pass: the boss was told in the report; nothing above depends on a pick.

## Perry's picks (2026-12-06, AskUserQuestion)
Features for the NEXT Retold round: "Save-status pill, Resume card, Coach tour" (all three). Not in 1.1.1; queue for the next comeup run. Reduce Motion coverage test was not picked.
Retold ship: "TestFlight only, I check it first (Recommended)" = build 1.1.1 to TestFlight, prepare the App Store record, stop; Perry does a short phone check, then says go.
