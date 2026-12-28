import Foundation

/// The user-facing strings PLAN already fixes, verbatim, so WellnessLint has real copy to
/// check before any string catalog exists. Not wired to any view in R3.
enum AppCopy {
    /// PLAN section 8: why suggestions are unavailable on a phone without Apple Intelligence.
    static let newerPhoneReason = "Suggestions need a newer iPhone; everything else works"
    /// PLAN section 8: why suggestions are unavailable while Apple Intelligence is off.
    static let appleIntelligenceOffReason = "Turn on Apple Intelligence in Settings to get suggested questions"
    /// PLAN section 8: why suggestions are unavailable while models are downloading.
    static let modelsDownloadingReason = "Suggestions will appear once your phone finishes downloading them"

    /// PLAN section 7: the line that reinstates an interrupted open question.
    static let reinstatement = "Take a second. Where were you, what time of year, who was around \u{2014} then talk."
    /// PLAN section 5.2: the nudge notification body.
    static let nudgeWaiting = "One question waiting"
    /// PLAN section 9: the fallback explanation for unsupported phones.
    static let fallback = "Suggested questions use Apple Intelligence on supported iPhones; recording, filing and browsing work on every iPhone running iOS 26."

    /// R6b: first-run microphone prompt.
    static let micPrompt = "Retold records your voice while you talk through a memory."
    /// R6b: first-run grant button.
    static let micAllow = "Allow microphone"
    /// R6b: shown when the microphone grant is denied.
    static let micDenied = "Microphone access is off. Turn it on in Settings to record."
    /// R6b: home screen record button.
    static let recordButton = "Record a memory"
    /// R6b: recorder stop button.
    static let stopButton = "Stop"
    /// R6b: recorder resume button while interrupted.
    static let resumeButton = "Resume"
    /// R6b: recorder state label while recording.
    static let recordingLabel = "Recording"
    /// Recorder state label while the engine is starting, before audio is captured.
    static let startingLabel = "Getting ready…"
    /// Recorder state label while the file is being finalized after Stop.
    static let savingLabel = "Saving…"
    /// Recorder: the live-words area before the first words arrive (comeup run 3).
    static let liveTextPlaceholder = "Start talking whenever you’re ready. Your words will appear here."
    /// VoiceOver label for the playback scrubber.
    static let playbackPosition = "Playback position"
    /// VoiceOver hint on a transcript line: tapping plays the recording from there (comeup run 3).
    static let seekHint = "Plays the recording from this line."
    /// VoiceOver label prefix for a remove (trash) button; the item name follows.
    static let removeLabel = "Remove"
    /// Settings sheet dismiss button.
    static let doneButton = "Done"
    /// Confirm flow: shown until there is a title. Only the title is required (Perry 2026-11-12:
    /// the sheet read as if every section had to be answered first).
    static let titleNeededHint = "Only a title is needed to file. Everything else is optional."
    /// R6b: recorder state label while interrupted.
    static let pausedLabel = "Paused"
    /// R6b: the store failed to open at launch.
    static let startupFailedTitle = "Retold could not start"
    static let startupFailed = "Retold could not open its storage. Try again, or restart the app."
    static let tryAgain = "Try again"
    /// Whisper pass (1.1.0): the one-time offer and the Settings row's title.
    static let betterTranscriptsTitle = "Better transcripts"
    /// The one-time offer's message.
    static let betterTranscriptsOffer = "Download a 632 MB speech model that hears names and words more accurately. It writes your transcript on this iPhone after you stop. It downloads on Wi-Fi only."
    /// The offer's accept button.
    static let downloadOnWiFi = "Download on Wi-Fi"
    /// The offer's decline button.
    static let notNow = "Not now"
    /// Settings row: the model is not on the phone.
    static let whisperDownloadButton = "Download (632 MB, Wi-Fi)"
    /// Settings row: asked for, no Wi-Fi yet.
    static let whisperWaitingForWiFi = "Waiting for Wi-Fi. Keep Retold open on Wi-Fi to download."
    /// Settings row: download progress.
    static func whisperDownloading(_ percent: Int) -> String { "Downloading, \(percent)%" }
    /// Settings row: the first load after the download.
    static let whisperPreparing = "Getting the model ready. This can take a few minutes."
    /// Settings row: the model is on the phone.
    static func whisperReady(_ megabytes: Int) -> String { "On this iPhone (\(megabytes) MB)" }
    /// Settings row: remove the model.
    static let whisperDelete = "Delete the model"
    /// Settings row: the download or preparation failed; the detail follows.
    static let whisperFailed = "The download did not finish. Check your connection and try again."
    /// Settings footnote.
    static let whisperFootnote = "With the model, Retold writes the transcript you keep after you stop. Without it, Retold keeps the live transcript. Recordings never leave this iPhone."
    /// R6b: home screen title (the week-0 scaffold's, moved here so views carry no literals).
    static let homeTitle = "Retold"
    static let filedLabel = "Filed"
    static let homeEmptyTitle = "Your stories will gather here"
    static let homeEmptyMessage = "Tap the red button and tell one story, in your own words."
    static let browseHeader = "Browse"
    /// R6b spec 7a: the recorder banner after 20 minutes of recording.
    static let lengthWarning = "Retold stops this recording at 30 minutes."

    /// R7a: heading for captures that have not been filed.
    static let unfiledHeader = "Unfiled"
    /// R7a: state shown while a capture is being transcribed.
    static let transcribingLabel = "Transcribing…"
    /// R7a: state shown when a capture has no transcript.
    static let noTranscriptLabel = "No transcript — you can still file it"
    /// R7a: confirm-flow filing action.
    static let fileButton = "File it"
    /// R7a: label for an unaccepted suggestion.
    static let suggestedLabel = "suggested"
    /// R7a: accepts a suggested value.
    static let acceptButton = "Use this"
    /// Confirm flow: the accept button once the suggestion is in use (comeup run 3).
    static let acceptedButton = "Using this"
    /// Confirm flow: header over the recording's own words, above the title (comeup run 3).
    static let whatYouSaidHeader = "What you said"
    /// Confirm flow: the fold over people, places and questions for later (comeup run 3, F4).
    static let moreDetails = "More details"
    /// VoiceOver values for the More details fold.
    static let expandedValue = "Expanded"
    static let collapsedValue = "Collapsed"
    /// Confirm flow: how many suggestions wait inside the fold.
    static func suggestionsWaiting(_ count: Int) -> String {
        count == 1 ? "1 suggestion" : "\(count) suggestions"
    }
    /// R7a: rejects a suggested value.
    static let rejectButton = "Not this"
    /// R7a: confirm-flow title section.
    static let titleHeader = "Title"
    /// R7a: prompt for a user-authored title.
    static let titlePlaceholder = "Type a title"
    /// R7a: confirm-flow period section.
    static let periodHeader = "Period"
    /// R7a: period picker option for no period.
    static let noPeriod = "Not in a period"
    /// Home: under a period's name when it holds no stories yet (comeup run 3).
    static let noStoriesYet = "Nothing told yet. Start anywhere."
    /// R7a: period picker option for a new period.
    static let newPeriod = "New period…"
    /// R7a: prompt for a new period title.
    static let newPeriodPlaceholder = "Name the period"
    /// R7a: confirm-flow when section.
    static let whenHeader = "When"
    /// R7a: year mode for the when answer.
    static let whenYear = "Year"
    /// R7a: age mode for the when answer.
    static let whenAge = "Age"
    /// R7a: action for leaving the when answer open.
    static let notSure = "Not sure"
    /// When: locks the wheel's answer into one checked row (Perry 2026-11-12).
    static let whenSetButton = "Set"
    /// When: reopens the wheel after Set.
    static let changeButton = "Change"
    /// R7a: confirm-flow people section.
    static let peopleHeader = "People"
    /// R7a: confirm-flow place section.
    static let placesHeader = "Place"
    /// R7a: action for adding a person.
    static let addPerson = "Add a person"
    /// R7a: action for adding a place.
    static let addPlace = "Add a place"
    /// R7a: prefix for reusing an existing entity.
    static let sameAs = "Same as"
    /// R7a: option for creating a person.
    static let newPerson = "New person"
    /// R7a: option for creating a place.
    static let newPlace = "New place"
    /// R7a: confirm-flow follow-up section.
    static let followUpsHeader = "Questions for later"
    /// R7a: keeps a follow-up question open.
    static let later = "Later"
    /// R7a: retires a follow-up question.
    static let notThisOne = "Not this one"
    /// R7a: progress copy while suggestions are generated.
    static let findingSuggestions = "Looking for names and places…"
    /// R7a: action for cancelling suggestion generation.
    static let skipSuggestions = "Skip suggestions"
    /// R7a: settings screen title.
    static let settingsTitle = "Settings"
    /// R7a: setting that enables filing suggestions.
    static let suggestionsToggle = "Suggestions"
    /// R7a: explanation of where suggestions are generated.
    static let suggestionsFootnote = "Suggestions are made on this iPhone."
    static let pageColorTitle = "Background"
    static let pageColorCream = "Cream"
    static let pageColorWhite = "White"
    static let pageColorFootnote = "Dark mode follows your iPhone."

    /// R7b: title shown for an episode whose title is not confirmed.
    static let untitled = "Untitled"
    /// R7b: title of the Places list.
    static let placesTitle = "Places"
    /// R7b: title of the Themes page.
    static let themesTitle = "Themes"
    /// R7b: title of the Periods page.
    static let periodsTitle = "Periods"
    /// R7b: action for adding a period.
    static let addPeriod = "Add a period"
    /// R7b: action for renaming a period.
    static let renamePeriod = "Rename"
    /// R7b: footnote shown when a period title is a duplicate.
    static let duplicatePeriod = "There is already a period with that name."
    /// R7b: save action in the period sheet.
    static let saveButton = "Save"
    /// R7b: cancel action in the period sheet.
    static let cancelButton = "Cancel"
    /// Empty page: title when a page has no questions and no stories yet.
    static let emptyTitle = "Nothing here yet"
    /// Empty page: the one action, to leave an empty page.
    static let goBack = "Go back"
    /// Empty period page: what will appear.
    static let emptyPeriodMessage = "Stories you file under this period will appear here."
    /// Empty person page: what will appear.
    static let emptyPersonMessage = "Stories that mention this person will appear here."
    /// Empty place page: what will appear.
    static let emptyPlaceMessage = "Stories filed at this place will appear here."
    /// Empty People list: title.
    static let noPeopleTitle = "No people yet"
    /// Empty People list: what will appear.
    static let noPeopleMessage = "People you confirm while filing a story will appear here."
    /// Empty Places list: title.
    static let noPlacesTitle = "No places yet"
    /// Empty Places list: what will appear.
    static let noPlacesMessage = "Places you confirm while filing a story will appear here."
    /// Themes page: title when every question has been answered or set aside.
    static let themesEmptyTitle = "All caught up"
    /// Themes page: why the list is empty and what brings questions back.
    static let themesEmptyMessage = "You have been through every question for now. New ones appear as you record more memories."
    /// Alert title when recording cannot start because the microphone is off.
    static let micBlockedTitle = "Microphone is off"
    /// Alert action that opens the iOS Settings page for this app.
    static let openSettings = "Open Settings"
    /// Alert title when a question action could not be saved.
    static let saveFailedTitle = "That did not save"
    /// Alert message when a question action could not be saved.
    static let saveFailedMessage = "Try again in a moment."
    /// Alert dismiss button.
    static let okButton = "OK"
    /// Set-aside page: title, also the Home link.
    static let setAsideTitle = "Set-aside questions"
    /// Set-aside page: empty title.
    static let setAsideEmptyTitle = "Nothing set aside"
    /// Set-aside page: empty message.
    static let setAsideEmptyMessage = "Questions you choose Not this one on appear here, so you can bring them back."
    /// Set-aside page: action that reopens a question.
    static let bringBack = "Bring back"
    /// Alert title when a recording could not start.
    static let startFailedTitle = "Recording could not start"
    /// Alert message prefix; the technical detail follows it.
    static let startFailedMessage = "Nothing was recorded. Close Retold and try again. Details: "
    /// Alert message when a call or another app holds the microphone.
    static let micBusy = "A call or another app is using the microphone. Try again when it\u{2019}s finished."
    /// R7b: heading for the open questions on a page.
    static let questionsHeader = "Questions"
    /// R7b: action for answering a question by recording.
    static let answerNow = "Answer now"
    /// R7b: heading for an episode's recordings.
    static let recordingsHeader = "Recordings"
    /// R7b: state shown when a recording has no transcript.
    static let noTranscript = "No transcript"
    /// R7b: state shown when a recording's audio file is gone.
    static let audioMissing = "The recording file is missing."
    static let playbackFailed = "This recording could not play. Try again in a moment."
    /// R7b: play action.
    static let playButton = "Play"
    /// R7b: pause action.
    static let pauseButton = "Pause"
    /// R7b: recorder label while a capture answers a question.
    static let answeringLabel = "Answering"
    /// R7b: settings action that builds the export.
    static let exportButton = "Export everything"
    /// R7b: fixed line shown beside the export action.
    static let exportNote = "Recordings may name other people."
    /// R7b: progress copy while the export is built.
    static let preparingExport = "Preparing the export…"
    /// R7b: footnote shown when the export fails.
    static let exportFailed = "The export could not be made. Try again."
    /// R7b: label of the share link for a finished export.
    static let shareExport = "Share the export"
    /// R7c: swipe action that deletes an unfiled recording.
    static let deleteAction = "Delete"
    /// R7c: title of the delete confirmation.
    static let deleteRecordingTitle = "Delete this recording?"
    /// R7c: message of the delete confirmation.
    static let deleteRecordingMessage = "The recording and its transcript will be removed from this phone. This can't be undone."
    /// R7c: label of the confirming delete button.
    static let deleteRecordingConfirm = "Delete recording"
    /// R7c: alert shown when a delete fails.
    static let deleteFailed = "The recording couldn't be deleted. Try again."

    // comeup run 5 (Perry's picks, 2026-12-06).
    /// Recorder: the true statement that audio and journal are on disk while recording.
    static let keptOnPhoneLabel = "Kept on this iPhone as you speak"
    /// Home resume card: heading, button and the count line.
    static let resumeTitle = "Pick up where you left off"
    static let finishFilingButton = "Finish filing"
    static func resumeWaiting(_ count: Int) -> String {
        count == 1 ? "1 recording is waiting to be filed." : "\(count) recordings are waiting to be filed."
    }
    /// Home coach tour, shown once on an empty library.
    static let tourTitle = "How Retold works"
    static let tourStep1 = "Tap the red button and tell one story, in your own words."
    static let tourStep2 = "Stop when you are done. Retold keeps your words as you said them."
    static let tourStep3 = "File it under a title, and find it later by person, place or time."
    static let tourDone = "Got it"

    // 2026-12-27: say more about your own words.
    static let threadTitle = "Say more"
    static let threadHint = "Tap the words you want to say more about."
    static let threadNeedsMore = "Pick a word or two more."
    /// Story page: the question a recording answered, above that recording.
    static let answeredLabel = "In answer to"

    // 2026-12-27: Home asks first, and one thing a day comes back.
    static let homeGreeting = "What comes to mind?"
    /// Under Home's round record button.
    static let tapToRecord = "Tap to record"
    static let returnHeader = "Listen again"
    static let returnQuestionHeader = "A question for you"
    static let hearAgain = "Hear it again"
    static let notToday = "Not today"
    static let openStory = "Open the story"
    /// Person page: the lines in which the user said this name.
    static let inYourWords = "In your words"

    /// The three tabs.
    static let homeTab = "Home"
    static let recordTab = "Record"
    static let libraryTitle = "Library"
    static let editPeriods = "Add or rename periods"
    /// The questions behind the one a page shows.
    static let moreQuestions = "More questions"

    static let all: [String] = [
        homeTab,
        recordTab,
        libraryTitle,
        editPeriods,
        moreQuestions,
        homeGreeting,
        tapToRecord,
        returnHeader,
        returnQuestionHeader,
        hearAgain,
        notToday,
        openStory,
        inYourWords,
        threadTitle,
        threadHint,
        threadNeedsMore,
        answeredLabel,
        keptOnPhoneLabel,
        resumeTitle,
        finishFilingButton,
        resumeWaiting(1),
        resumeWaiting(2),
        tourTitle,
        tourStep1,
        tourStep2,
        tourStep3,
        tourDone,
        newerPhoneReason,
        appleIntelligenceOffReason,
        modelsDownloadingReason,
        reinstatement,
        nudgeWaiting,
        fallback,
        micPrompt,
        micAllow,
        micDenied,
        recordButton,
        stopButton,
        resumeButton,
        recordingLabel,
        startingLabel,
        savingLabel,
        liveTextPlaceholder,
        noStoriesYet,
        playbackPosition,
        seekHint,
        playbackFailed,
        removeLabel,
        doneButton,
        titleNeededHint,
        pausedLabel,
        startupFailed,
        homeTitle,
        filedLabel,
        homeEmptyTitle,
        homeEmptyMessage,
        browseHeader,
        lengthWarning,
        unfiledHeader,
        transcribingLabel,
        noTranscriptLabel,
        fileButton,
        suggestedLabel,
        acceptButton,
        acceptedButton,
        whatYouSaidHeader,
        moreDetails,
        expandedValue,
        collapsedValue,
        suggestionsWaiting(1),
        suggestionsWaiting(2),
        rejectButton,
        titleHeader,
        titlePlaceholder,
        periodHeader,
        noPeriod,
        newPeriod,
        newPeriodPlaceholder,
        whenHeader,
        whenYear,
        whenAge,
        notSure,
        whenSetButton,
        changeButton,
        peopleHeader,
        placesHeader,
        addPerson,
        addPlace,
        sameAs,
        newPerson,
        newPlace,
        followUpsHeader,
        later,
        notThisOne,
        findingSuggestions,
        skipSuggestions,
        settingsTitle,
        suggestionsToggle,
        suggestionsFootnote,
        pageColorTitle, pageColorCream, pageColorWhite, pageColorFootnote,
        untitled,
        placesTitle,
        themesTitle,
        startFailedTitle,
        startFailedMessage,
        micBusy,
        setAsideTitle,
        setAsideEmptyTitle,
        setAsideEmptyMessage,
        bringBack,
        micBlockedTitle,
        openSettings,
        saveFailedTitle,
        saveFailedMessage,
        okButton,
        emptyTitle,
        goBack,
        emptyPeriodMessage,
        emptyPersonMessage,
        emptyPlaceMessage,
        noPeopleTitle,
        noPeopleMessage,
        noPlacesTitle,
        noPlacesMessage,
        themesEmptyTitle,
        themesEmptyMessage,
        periodsTitle,
        addPeriod,
        renamePeriod,
        duplicatePeriod,
        saveButton,
        cancelButton,
        questionsHeader,
        answerNow,
        recordingsHeader,
        noTranscript,
        audioMissing,
        playButton,
        pauseButton,
        answeringLabel,
        exportButton,
        exportNote,
        preparingExport,
        exportFailed,
        shareExport,
        deleteAction,
        deleteRecordingTitle,
        deleteRecordingMessage,
        deleteRecordingConfirm,
        deleteFailed,
        startupFailedTitle,
        tryAgain,
        betterTranscriptsTitle,
        betterTranscriptsOffer,
        downloadOnWiFi,
        notNow,
        whisperDownloadButton,
        whisperWaitingForWiFi,
        whisperDownloading(40),
        whisperPreparing,
        whisperReady(640),
        whisperDelete,
        whisperFailed,
        whisperFootnote,
    ]
}
