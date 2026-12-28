import XCTest

/// Flow checks that are not App Store screenshots (comeup run 2). Each attaches `check-*`
/// screenshots, which screenshots.yml uploads as the ui-checks artifact for Claude to read.
/// Labels are AppCopy's strings, copied (the UI-test bundle cannot see app code).
@MainActor
final class FlowTests: XCTestCase {
    /// Startup failure shows a designed error state whose Try again recovers without a relaunch.
    /// `-RetoldFailFirstStart` (DEBUG only) makes the first storage open throw.
    func testStartupFailureTryAgainRecovers() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo", "-RetoldFailFirstStart"]
        app.launch()

        let tryAgain = app.buttons["Try again"].firstMatch
        XCTAssertTrue(tryAgain.waitForExistence(timeout: 10), "Startup failure has no Try again button")
        XCTAssertTrue(app.staticTexts["Retold could not start"].exists, "Startup failure title missing")
        attach(app, named: "check-startup-failed")

        tryAgain.tap()
        let recordButton = app.buttons["Record a memory"].firstMatch
        XCTAssertTrue(recordButton.waitForExistence(timeout: 10), "Try again did not reach Home")
        attach(app, named: "check-startup-recovered")
    }

    /// Largest accessibility text size (house style rule 18, "check at AX5"): Home and the confirm
    /// sheet must still show their primary content. Screenshots go to the ui-checks artifact.
    func testAccessibilityTextSizeHomeAndConfirm() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-RetoldDemo",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ]
        app.launch()

        let recordButton = app.buttons["Record a memory"].firstMatch
        XCTAssertTrue(recordButton.waitForExistence(timeout: 10), "Home did not appear at AX5")
        settle(1.0)
        attach(app, named: "check-ax5-home")

        let unfiled = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Grandpa Joe taught me")).firstMatch
        // At AX5 the list is far taller than the screen and lazy: swipe until the row is hittable.
        _ = unfiled.waitForExistence(timeout: 5)
        for _ in 0..<6 where !(unfiled.exists && unfiled.isHittable) {
            app.swipeUp()
        }
        guard unfiled.exists, unfiled.isHittable else {
            XCTFail("Unfiled demo row not reachable at AX5")
            return
        }
        unfiled.tap()
        let fileButton = app.buttons["File it"].firstMatch
        XCTAssertTrue(fileButton.waitForExistence(timeout: 15), "Confirm sheet did not appear at AX5")
        settle(2.0)
        attach(app, named: "check-ax5-confirm")
    }

    /// A recording that cannot play says so (comeup run 2 P4). The demo's audio files are four
    /// placeholder bytes, so AVAudioPlayer cannot decode them: the failure path, every time.
    /// Also shows the story page's new order (recordings before questions).
    func testPlaybackFailureIsVisible() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo"]
        app.launch()

        let story = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Summers at the lake house")).firstMatch
        _ = story.waitForExistence(timeout: 10)
        for _ in 0..<6 where !(story.exists && story.isHittable) {
            app.swipeUp()
        }
        guard story.exists, story.isHittable else {
            XCTFail("Demo story row not reachable")
            return
        }
        story.tap()
        settle(1.0)
        attach(app, named: "check-story-order")

        let play = app.buttons["Play"].firstMatch
        XCTAssertTrue(play.waitForExistence(timeout: 10), "Story page has no Play button")
        play.tap()
        let failure = app.staticTexts["This recording could not play. Try again in a moment."].firstMatch
        XCTAssertTrue(failure.waitForExistence(timeout: 5), "Playback failure is not shown")
        attach(app, named: "check-playback-failed")
    }

    /// V5 (Perry's pick): the story page folds its questions into one "Questions (n)" row under the
    /// recordings; opening it shows the offers.
    func testStoryQuestionsFoldIntoOneRow() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo"]
        app.launch()
        guard openStory(in: app) else { return }

        let folded = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Questions (")).firstMatch
        // Below the recordings, so on a long story it is built only once scrolled near.
        for _ in 0..<4 where !(folded.waitForExistence(timeout: 2) && folded.isHittable) { app.swipeUp() }
        XCTAssertTrue(folded.exists, "No folded Questions row on the story page")
        XCTAssertFalse(app.buttons["Answer now"].exists, "Questions are not folded")
        folded.tap()
        // The list is lazy: opened offer rows below the fold exist only once scrolled into view.
        let answer = app.buttons["Answer now"].firstMatch
        for _ in 0..<4 {
            if answer.waitForExistence(timeout: 2) { break }
            app.collectionViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(answer.waitForExistence(timeout: 2), "Questions did not open")
        settle(1.0)
        attach(app, named: "check-story-questions-open")
    }

    /// V2 (Perry's pick): File it shows a brief "Filed: <title>" pill on Home.
    func testFilingShowsFiledPill() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo"]
        app.launch()

        let unfiled = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Grandpa Joe taught me")).firstMatch
        XCTAssertTrue(unfiled.waitForExistence(timeout: 10), "Unfiled demo row missing")
        unfiled.tap()
        let useTitle = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Use this")).firstMatch
        XCTAssertTrue(useTitle.waitForExistence(timeout: 15), "Confirm sheet has no suggestion")
        useTitle.tap()
        let fileButton = app.buttons["File it"].firstMatch
        XCTAssertTrue(fileButton.waitForExistence(timeout: 5), "No File it button")
        fileButton.tap()
        let pill = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Filed: ")).firstMatch
        XCTAssertTrue(pill.waitForExistence(timeout: 5), "No Filed pill after File it")
        attach(app, named: "check-filed-pill")
    }

    /// Perry 2026-11-12: File it without a title must not look dead. It stays tappable, keeps the
    /// sheet open, and puts the cursor in the title field; the hint says only a title is needed.
    func testFileWithoutTitleFocusesTitle() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo"]
        app.launch()

        let unfiled = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Grandpa Joe taught me")).firstMatch
        XCTAssertTrue(unfiled.waitForExistence(timeout: 10), "Unfiled demo row missing")
        unfiled.tap()
        let fileButton = app.buttons["File it"].firstMatch
        XCTAssertTrue(fileButton.waitForExistence(timeout: 15), "No File it button")
        XCTAssertTrue(fileButton.isEnabled, "File it is greyed out without a title")
        fileButton.tap()
        let titleField = app.textFields["Type a title"].firstMatch
        XCTAssertTrue(titleField.waitForExistence(timeout: 5), "Title field missing")
        XCTAssertTrue(fileButton.exists, "Sheet closed without a title")
        // Focus check by behaviour: typing without tapping the field lands in the title.
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5),
                      "File it without a title did not bring up the keyboard")
        app.typeText("Fishing")
        XCTAssertEqual(titleField.value as? String, "Fishing", "Typing did not land in the title")
        attach(app, named: "check-file-needs-title")
    }

    /// Perry 2026-11-12: an age chosen in When must be the age that is filed.
    func testAgePickIsFiled() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo"]
        app.launch()

        let unfiled = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Grandpa Joe taught me")).firstMatch
        XCTAssertTrue(unfiled.waitForExistence(timeout: 10), "Unfiled demo row missing")
        unfiled.tap()
        let titleField = app.textFields["Type a title"].firstMatch
        XCTAssertTrue(titleField.waitForExistence(timeout: 15), "Title field missing")
        titleField.tap()
        app.typeText("Age check")
        let ageSegment = app.buttons["Age"].firstMatch
        for _ in 0..<4 where !ageSegment.isHittable { app.swipeUp() }
        XCTAssertTrue(ageSegment.waitForExistence(timeout: 5), "No Age segment")
        ageSegment.tap()
        let wheel = app.pickerWheels.firstMatch
        XCTAssertTrue(wheel.waitForExistence(timeout: 5), "No When wheel")
        wheel.adjust(toPickerWheelValue: "12")
        settle(0.5)
        // Set folds the wheel into one checked row, so a stray scroll cannot change the answer.
        app.buttons["Set"].firstMatch.tap()
        let locked = app.descendants(matching: .any)["whenLocked"].firstMatch
        XCTAssertTrue(locked.waitForExistence(timeout: 3), "Set did not lock the answer")
        XCTAssertTrue(locked.label.contains("Age 12"), "Locked row reads \(locked.label)")
        XCTAssertFalse(app.pickerWheels.firstMatch.exists, "Wheel still shown after Set")
        attach(app, named: "check-when-locked")
        app.buttons["File it"].firstMatch.tap()
        let filedAge = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Age 12")).firstMatch
        // Home's list is lazy and the new story may land below the fold: scroll until it appears.
        _ = filedAge.waitForExistence(timeout: 4)
        for _ in 0..<8 where !filedAge.exists {
            app.swipeUp()
            _ = filedAge.waitForExistence(timeout: 1)
        }
        attach(app, named: "check-age-filed")
        XCTAssertTrue(filedAge.exists, "Home row does not show the filed age")
    }

    /// Dark mode (comeup run 3): Home, the recorder and a story page in the dark palette, so the
    /// accent, OnAccent and card colours are seen in both appearances. `-RetoldDark` is DEBUG only.
    func testDarkModeMainScreens() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo", "-RetoldDark"]
        app.launch()

        let recordButton = app.buttons["Record a memory"].firstMatch
        XCTAssertTrue(recordButton.waitForExistence(timeout: 10), "Home did not appear in dark mode")
        settle(1.0)
        attach(app, named: "check-dark-home")

        recordButton.tap()
        let stopButton = app.buttons["Stop"].firstMatch
        XCTAssertTrue(stopButton.waitForExistence(timeout: 10), "Recorder did not appear in dark mode")
        settle(2.0)
        attach(app, named: "check-dark-recorder")
        stopButton.tap()
        XCTAssertTrue(recordButton.waitForExistence(timeout: 10), "Stop did not return Home")

        guard openStory(in: app) else { return }
        attach(app, named: "check-dark-story")
    }

    /// First run (comeup 4): the microphone screen on the paper canvas with its one primary action.
    /// `-RetoldFirstRun` is DEBUG only; the Allow button is never tapped.
    func testFirstRunScreen() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo", "-RetoldFirstRun"]
        app.launch()
        let allow = app.buttons["Allow microphone"].firstMatch
        XCTAssertTrue(allow.waitForExistence(timeout: 10), "First run did not show Allow microphone")
        settle(1.0)
        attach(app, named: "check-first-run")
    }

    /// Resume card (comeup 5): the demo's unfiled recording is offered at the top of Home, and its
    /// button opens the confirm sheet.
    func testResumeCardOpensConfirm() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo", "-RetoldResume"]
        app.launch()
        let finish = app.buttons["Finish filing"].firstMatch
        XCTAssertTrue(finish.waitForExistence(timeout: 10), "Resume card is missing")
        settle(1.0)
        attach(app, named: "check-resume-card")
        finish.tap()
        XCTAssertTrue(app.buttons["File it"].firstMatch.waitForExistence(timeout: 15), "Finish filing did not open the confirm sheet")
    }

    /// Coach tour (comeup 5): shown once; Got it dismisses it. `-RetoldTour` (DEBUG) forces it.
    func testCoachTourShows() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo", "-RetoldTour"]
        app.launch()
        let gotIt = app.buttons["Got it"].firstMatch
        XCTAssertTrue(gotIt.waitForExistence(timeout: 10), "Coach tour is missing")
        settle(1.0)
        attach(app, named: "check-coach-tour")
    }

    /// 2026-12-27: Home brings one old recording back; hearing it opens the listening page; putting
    /// it away removes it for the day.
    func testReturnCardListensAndGoesAway() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo", "-RetoldReturn"]
        app.launch()
        XCTAssertTrue(app.staticTexts["What comes to mind?"].waitForExistence(timeout: 10), "Home does not ask")
        let hear = app.buttons["Hear it again"].firstMatch
        XCTAssertTrue(hear.waitForExistence(timeout: 5), "Nothing came back on Home")
        settle(1.0)
        attach(app, named: "check-return-card")
        hear.tap()
        let open = app.buttons["Open the story"].firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: 5), "Hear it again did not open the listening page")
        // Tapping Hear it again plays at once, and the clock moves.
        XCTAssertTrue(app.buttons["Pause"].firstMatch.waitForExistence(timeout: 5), "The recording is not playing")
        let clock = app.staticTexts["listenClock"].firstMatch
        let moved = expectation(for: NSPredicate(format: "NOT (label BEGINSWITH %@)", "0:00"), evaluatedWith: clock)
        wait(for: [moved], timeout: 8)
        attach(app, named: "check-listen")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let away = app.buttons["Not today"].firstMatch
        XCTAssertTrue(away.waitForExistence(timeout: 5), "Return card has no Not today")
        away.tap()
        XCTAssertTrue(hear.waitForNonExistence(timeout: 5), "Not today left the card on Home")
        // The same recording's row is on screen now, and its button says whether it still plays.
        let row = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "The treehouse we built")).firstMatch
        XCTAssertTrue(row.isHittable, "The recording's row is not on screen")
        XCTAssertTrue(app.buttons["Play"].firstMatch.exists, "No play buttons on Home")
        XCTAssertFalse(app.buttons["Pause"].exists, "Still playing after leaving the listening page")
        attach(app, named: "check-life-line")
        app.swipeUp()
        settle(1.0)
        // The big button has scrolled away, so recording moves to the top bar.
        XCTAssertTrue(app.navigationBars.buttons["Record a memory"].firstMatch.waitForExistence(timeout: 3),
                      "Record is out of reach once Home is scrolled")
        attach(app, named: "check-life-line-gaps")
    }

    /// 2026-12-27: pick your own words in a line, get a question about them, and answer it aloud.
    func testSayMoreAsksAboutPickedWords() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo"]
        app.launch()
        guard openStory(in: app) else { return }
        let more = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Say more: and the porch door")).firstMatch
        for _ in 0..<4 where !(more.exists && more.isHittable) { app.swipeUp() }
        guard more.exists, more.isHittable else {
            XCTFail("No Say more button on the line")
            return
        }
        more.tap()
        let word = app.buttons["porch"].firstMatch
        XCTAssertTrue(word.waitForExistence(timeout: 5), "The line's words are not shown")
        word.tap()
        app.buttons["door"].firstMatch.tap()
        let question = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "You said \u{201C}porch door")).firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 5), "No question about the picked words")
        settle(0.5)
        attach(app, named: "check-say-more")
        app.buttons["Answer now"].firstMatch.tap()
        let stop = app.buttons["Stop"].firstMatch
        XCTAssertTrue(stop.waitForExistence(timeout: 10), "Answer now did not open the recorder")
        settle(1.0)
        XCTAssertTrue(stop.isHittable, "The sheet still covers the recorder")
        attach(app, named: "check-say-more-recorder")
    }

    /// Opens the demo story "Summers at the lake house" from Home.
    private func openStory(in app: XCUIApplication) -> Bool {
        let story = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Summers at the lake house")).firstMatch
        _ = story.waitForExistence(timeout: 10)
        for _ in 0..<6 where !(story.exists && story.isHittable) {
            app.swipeUp()
        }
        guard story.exists, story.isHittable else {
            XCTFail("Demo story row not reachable")
            return false
        }
        story.tap()
        settle(1.0)
        return true
    }

    private func settle(_ seconds: TimeInterval) {
        _ = XCTWaiter.wait(for: [XCTestExpectation(description: "settle")], timeout: seconds)
    }

    private func attach(_ app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
