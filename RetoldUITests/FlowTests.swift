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

        guard openStory(app) else { return }
        attach(app, named: "check-story-order")

        let play = app.buttons["Play"].firstMatch
        XCTAssertTrue(play.waitForExistence(timeout: 10), "Story page has no Play button")
        play.tap()
        let failure = app.staticTexts["This recording could not play. Try again in a moment."].firstMatch
        XCTAssertTrue(failure.waitForExistence(timeout: 5), "Playback failure is not shown")
        attach(app, named: "check-playback-failed")
    }

    /// A story page shows one question on a card, ready to answer, and folds the rest under it.
    func testStoryShowsOneQuestionAndFoldsTheRest() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo"]
        app.launch()
        guard openStory(app) else { return }

        // The list is lazy: rows below the fold exist only once scrolled into view.
        let more = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "More questions")).firstMatch
        for _ in 0..<6 where !(more.waitForExistence(timeout: 1) && more.isHittable) { app.swipeUp() }
        guard more.exists, more.isHittable else {
            XCTFail("No More questions row on the story page")
            return
        }
        let answers = app.buttons.matching(NSPredicate(format: "label == %@", "Answer now"))
        XCTAssertEqual(answers.count, 1, "The page should show one question before More questions is opened")
        settle(0.5)
        attach(app, named: "check-story-question")
        more.tap()
        for _ in 0..<4 {
            if answers.count > 1 { break }
            app.collectionViews.firstMatch.swipeUp()
            settle(0.5)
        }
        XCTAssertGreaterThan(answers.count, 1, "More questions did not open")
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
        // The filed story leaves Home for the Library, under no period.
        XCTAssertTrue(app.tabBars.buttons["Library"].waitForExistence(timeout: 5), "No Library tab")
        settle(1.0)
        app.tabBars.buttons["Library"].tap()
        let filedAge = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Age 12")).firstMatch
        // The list is lazy and the new story may land below the fold: scroll until it appears.
        _ = filedAge.waitForExistence(timeout: 4)
        for _ in 0..<8 where !filedAge.exists {
            app.swipeUp()
            _ = filedAge.waitForExistence(timeout: 1)
        }
        attach(app, named: "check-age-filed")
        XCTAssertTrue(filedAge.exists, "Library row does not show the filed age")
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

        guard openStory(app) else { return }
        attach(app, named: "check-dark-story")
    }

    /// Settings, Background: White changes the page and survives a relaunch, then Cream is put back
    /// for the tests that follow.
    func testWhiteBackgroundChoice() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo"]
        app.launch()
        chooseBackground("White", in: app)
        app.terminate()
        app.launch()

        let recordButton = app.buttons["Record a memory"].firstMatch
        XCTAssertTrue(recordButton.waitForExistence(timeout: 10), "Home did not appear after relaunch")
        settle(1.0)
        attach(app, named: "check-white-home")
        recordButton.tap()
        let stopButton = app.buttons["Stop"].firstMatch
        XCTAssertTrue(stopButton.waitForExistence(timeout: 10), "Recorder did not appear in white")
        settle(2.0)
        attach(app, named: "check-white-recorder")
        stopButton.tap()
        XCTAssertTrue(recordButton.waitForExistence(timeout: 10), "Stop did not return Home")
        if openStory(app) { attach(app, named: "check-white-story") }

        app.terminate()
        app.launch()
        chooseBackground("Cream", in: app)
    }

    private func chooseBackground(_ name: String, in app: XCUIApplication) {
        let gear = app.buttons["Settings"].firstMatch
        XCTAssertTrue(gear.waitForExistence(timeout: 10), "No Settings button")
        gear.tap()
        let picker = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Background")).firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 5), "No Background choice in Settings")
        // The menu opens from the value at the row's trailing end.
        picker.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        let option = app.buttons[name].firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 5), "No \(name) option")
        option.tap()
        settle(1.0)
        attach(app, named: "check-settings-\(name.lowercased())")
        app.buttons["Done"].firstMatch.tap()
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

    /// Launches again and again: a crash on SwiftUI's render thread showed in one launch of many
    /// (2026-12-28), so one clean launch proves little.
    func testResumeLaunchesStayUp() {
        for round in 1...8 {
            let app = XCUIApplication()
            app.launchArguments = ["-RetoldDemo", "-RetoldResume"]
            app.launch()
            let finish = app.buttons["Finish filing"].firstMatch
            XCTAssertTrue(finish.waitForExistence(timeout: 10), "Resume card is missing, launch \(round)")
            finish.tap()
            XCTAssertTrue(app.buttons["File it"].firstMatch.waitForExistence(timeout: 15), "Confirm sheet did not open, launch \(round)")
            XCTAssertEqual(app.state, .runningForeground, "The app went away, launch \(round)")
        }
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
        attach(app, named: "check-home-short")
        // The same recording's own page says whether it still plays.
        guard openStory(named: "The treehouse we built", in: "Early childhood", app) else { return }
        XCTAssertTrue(app.buttons["Play"].firstMatch.waitForExistence(timeout: 5), "No play button on the story")
        XCTAssertFalse(app.buttons["Pause"].exists, "Still playing after leaving the listening page")
    }

    /// The three tabs (Astra's layout): Library opens its shelves, and Record starts at once from there.
    func testTabsReachLibraryAndRecord() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo"]
        app.launch()
        let library = app.tabBars.buttons["Library"]
        XCTAssertTrue(library.waitForExistence(timeout: 10), "No Library tab")
        library.tap()
        XCTAssertTrue(row("Early childhood", in: app).waitForExistence(timeout: 5), "Library shows no periods")
        settle(1.0)
        attach(app, named: "check-library")
        for shelf in ["People", "Places"] {
            app.buttons[shelf].firstMatch.tap()
            settle(0.7)
            attach(app, named: "check-library-\(shelf.lowercased())")
        }
        XCTAssertTrue(row("the lake house", in: app).exists, "Places shows no place")
        app.tabBars.buttons["Record"].tap()
        let stop = app.buttons["Stop"].firstMatch
        XCTAssertTrue(stop.waitForExistence(timeout: 10), "The Record tab did not start a recording")
        settle(1.0)
        stop.tap()
        XCTAssertTrue(app.buttons["Record a memory"].firstMatch.waitForExistence(timeout: 10), "Stop did not return Home")
    }

    /// 2026-12-27: pick your own words in a line, get a question about them, and answer it aloud.
    func testSayMoreAsksAboutPickedWords() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo"]
        app.launch()
        guard openStory(app) else { return }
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
        // The story page behind the sheet has a question of its own: tap the one in reach.
        let answers = app.buttons.matching(NSPredicate(format: "label == %@", "Answer now")).allElementsBoundByIndex
        guard let answer = answers.first(where: \.isHittable) else {
            XCTFail("No Answer now in the sheet")
            return
        }
        answer.tap()
        let stop = app.buttons["Stop"].firstMatch
        XCTAssertTrue(stop.waitForExistence(timeout: 10), "Answer now did not open the recorder")
        settle(1.0)
        XCTAssertTrue(stop.isHittable, "The sheet still covers the recorder")
        let asked = app.staticTexts["answeringQuestion"].firstMatch
        XCTAssertTrue(asked.exists, "The recorder does not show the question")
        XCTAssertGreaterThan(asked.frame.height, 35, "The question is cut to one line")
        attach(app, named: "check-say-more-recorder")
    }

    /// A person's page opens from a story, and again from a story opened there.
    func testPeopleOpenFromStoriesAtAnyDepth() {
        let app = XCUIApplication()
        app.launchArguments = ["-RetoldDemo"]
        app.launch()
        guard openStory(app) else { return }
        let joe = app.buttons["Grandpa Joe"].firstMatch
        for depth in 1...2 {
            XCTAssertTrue(joe.waitForExistence(timeout: 5), "No Grandpa Joe on the story, depth \(depth)")
            joe.tap()
            guard app.navigationBars["Grandpa Joe"].firstMatch.waitForExistence(timeout: 5) else {
                XCTFail("Grandpa Joe did not open from the story, depth \(depth)")
                return
            }
            settle(0.7)
            // The row on the page: the Back button carries the same title.
            app.collectionViews.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Summers at the lake house"))
                .firstMatch.tap()
            XCTAssertTrue(app.staticTexts["storyTitle"].firstMatch.waitForExistence(timeout: 5), "Story did not open, depth \(depth)")
            settle(0.7)
        }
    }

    /// Largest text size: the recorder keeps the words and Stop, and a question's buttons stay whole.
    func testAccessibilityTextSizeRecorderAndQuestion() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-RetoldDemo",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Library"].waitForExistence(timeout: 10), "No Library tab at AX5")
        app.tabBars.buttons["Library"].tap()
        settle(1.0)
        attach(app, named: "check-ax5-library")
        let empty = row("Middle school", in: app)
        for _ in 0..<6 where !(empty.exists && empty.isHittable) { app.swipeUp() }
        guard empty.exists, empty.isHittable else {
            XCTFail("Middle school not reachable at AX5")
            return
        }
        empty.tap()
        let answer = app.buttons["Answer now"].firstMatch
        for _ in 0..<4 where !(answer.waitForExistence(timeout: 2) && answer.isHittable) { app.swipeUp() }
        guard answer.exists, answer.isHittable else {
            XCTFail("Answer now not reachable at AX5")
            return
        }
        settle(0.5)
        attach(app, named: "check-ax5-question")
        answer.tap()
        let stop = app.buttons["Stop"].firstMatch
        XCTAssertTrue(stop.waitForExistence(timeout: 10), "Recorder did not open at AX5")
        settle(2.0)
        XCTAssertTrue(stop.isHittable, "Stop is out of reach at AX5")
        let asked = app.staticTexts["answeringQuestion"].firstMatch
        // The question may be taller than its window, so compare frames: its centre can be off screen.
        let window = app.scrollViews["answeringWindow"].firstMatch
        XCTAssertTrue(asked.exists && window.exists, "The question is not on the recorder at AX5")
        XCTAssertGreaterThan(window.frame.height, 100, "The question is squeezed out at AX5")
        XCTAssertLessThan(asked.frame.minY, window.frame.maxY - 40, "The question is below its window at AX5")
        attach(app, named: "check-ax5-recorder")
    }

    private func row(_ text: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// Opens a demo story from the Library: its period, then its row.
    private func openStory(
        named title: String = "Summers at the lake house", in period: String = "Primary school", _ app: XCUIApplication
    ) -> Bool {
        let library = app.tabBars.buttons["Library"]
        guard library.waitForExistence(timeout: 10) else {
            XCTFail("No Library tab")
            return false
        }
        library.tap()
        let shelf = row(period, in: app)
        guard shelf.waitForExistence(timeout: 5) else {
            XCTFail("\(period) is not in the Library")
            return false
        }
        shelf.tap()
        // On the period's page only: the Library's row names the story too.
        guard app.navigationBars[period].firstMatch.waitForExistence(timeout: 5) else {
            XCTFail("\(period) did not open")
            return false
        }
        settle(0.7)
        row(title, in: app).tap()
        guard app.staticTexts["storyTitle"].firstMatch.waitForExistence(timeout: 5) else {
            XCTFail("\(title) did not open")
            return false
        }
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
