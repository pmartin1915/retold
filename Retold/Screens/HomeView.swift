import SwiftData
import SwiftUI

struct HomeView: View {
    let coordinator: CaptureCoordinator
    @Binding var autoPresentID: UUID?
    /// Filing sheets closed before File it, kept until the app quits so a swipe loses nothing. Held
    /// by RootView: Home is rebuilt after every recording.
    @Binding var drafts: [UUID: ConfirmDraft]

    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AudioPlayback.self) private var playback
    @Environment(\.openURL) private var openURL
    @Query(
        filter: #Predicate<Capture> { $0.episode == nil },
        sort: [SortDescriptor(\Capture.createdAt, order: .reverse)]
    ) private var unfiledCaptures: [Capture]
    @Query(sort: \Period.sortOrder) private var periods: [Period]
    @Query(sort: \Episode.createdAt, order: .reverse) private var episodes: [Episode]

    @State private var selectedCapture: Capture?
    @State private var selectedAnsweredPeriodID: UUID?
    @State private var showingSettings = false
    @State private var outcomes: [UUID: FilingOutcome] = [:]
    /// Set by the filing sheet's Delete; carried out once the sheet has closed.
    @State private var deleteAfterSheetID: UUID?
    // The id, never a Capture: reading a property of a deleted SwiftData model can trap.
    @State private var pendingDeleteID: UUID?
    @State private var deleteFailed = false
    @State private var micBlocked = false
    @State private var heroIsAway = false
    @ScaledMetric(relativeTo: .largeTitle) private var greetingSize: CGFloat = 44
    @State private var isSetUp = false
    /// Today's old recording or question, if any.
    @State private var returning: ReturnCandidate?
    @State private var demoReturnMemory = ReturnMemory()
    @State private var listening: Capture?
    /// comeup run 2, V2: the title just filed, shown briefly as a pill (BoardBound EarnToast.tsx).
    @State private var filedTitle: String?
    /// The title just filed, held until the confirm sheet has closed (comeup run 3, C7).
    @State private var pendingFiledTitle: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Whisper pass (docs/WHISPER-PASS-SPEC.md section 5): the one-time offer of the model.
    @AppStorage("retold.whisper.offered") private var whisperOffered = false
    @State private var showingWhisperOffer = false
    /// comeup run 5 (Perry's pick; BoardBound TodayTour): shown once, on an empty library.
    @AppStorage("retold.tour.done") private var tourDone = false

    private var sections: [TimelineSection] {
        Timeline.sections(
            periods: periods.map { PeriodRef(id: $0.id, title: $0.title, sortOrder: $0.sortOrder) },
            episodes: episodes.map { TimelineEpisode(id: $0.id, periodID: $0.period?.id, createdAt: $0.createdAt) }
        )
    }

    var body: some View {
        let sections = self.sections
        let periodsByID = Dictionary(periods.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let episodesByID = Dictionary(episodes.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        NavigationStack {
            List {
                // 2026-12-27 (Perry's pick): Home opens by asking, with Record in the lines.
                Section {
                    recordHero
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                }
                // comeup run 5 (Perry's pick; BoardBound's resume card): the newest fileable recording,
                // one tap from the confirm sheet, above the full Unfiled list.
                if showResume, let resumable = unfiledCaptures.first(where: isFileable) {
                    Section {
                        resumeCard(resumable)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets())
                    }
                }
                if showTour {
                    Section {
                        tourCard
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets())
                    }
                }
                if let returning {
                    Section {
                        returnCard(returning, periodsByID: periodsByID, episodesByID: episodesByID)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets())
                    }
                }
                if !unfiledCaptures.isEmpty {
                    EyebrowSection(AppCopy.unfiledHeader) {
                        ForEach(unfiledCaptures) { capture in
                            unfiledRow(capture)
                                // Not a full swipe: a full swipe must never delete without the dialog.
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(AppCopy.deleteAction, role: .destructive) { pendingDeleteID = capture.id }
                                }
                        }
                    }
                }
                // comeup run 2: an empty library says what will appear here (house style rule 12).
                // Periods stay below it: an empty period's page is where its opener lives.
                if unfiledCaptures.isEmpty && episodes.isEmpty {
                    Section {
                        ContentUnavailableView {
                            Label(AppCopy.homeEmptyTitle, systemImage: "waveform")
                        } description: {
                            Text(AppCopy.homeEmptyMessage)
                        }
                        .paperRows()
                    }
                }
                // One life, one line (2026-12-27, Perry's pick). Still keyed by period (comeup run 3,
                // C2), so a filed story moves its row, not every section.
                Section {
                    ForEach(Array(sections.enumerated()), id: \.element.period?.id) { index, section in
                        let stretch: LifeRail.Stretch = section.episodeIDs.isEmpty ? .open : .told
                        let isLast = index == sections.count - 1
                        if let ref = section.period {
                            if let period = periodsByID[ref.id] {
                                NavigationLink(destination: PeriodView(period: period)) {
                                    periodHeader(ref.title, isEmpty: section.episodeIDs.isEmpty)
                                }
                                .onLifeLine(LifeRail(
                                    above: index == 0 ? nil : railStretch(sections[index - 1]),
                                    below: isLast && section.episodeIDs.isEmpty ? nil : stretch,
                                    knot: stretch))
                            }
                        } else {
                            // Stories in no period are not on the line.
                            periodHeader(AppCopy.noPeriod, isEmpty: false)
                                .onLifeLine(LifeRail())
                        }
                        ForEach(section.episodeIDs, id: \.self) { id in
                            if let episode = episodesByID[id] {
                                EpisodeRow(episode: episode)
                                    .padding(DesignTokens.Spacing.m)
                                    .paperCard()
                                    .padding(.bottom, DesignTokens.Spacing.s)
                                    .onLifeLine(LifeRail(
                                        above: section.period == nil ? nil : .told,
                                        below: section.period == nil ? nil : .told))
                            }
                        }
                    }
                }
                // comeup run 2: browse links come after the user's own stories, not above them.
                EyebrowSection(AppCopy.browseHeader) {
                    NavigationLink(AppCopy.peopleHeader, destination: PeopleView())
                    NavigationLink(AppCopy.placesTitle, destination: PlacesView())
                    NavigationLink(AppCopy.themesTitle, destination: ThemesView())
                    NavigationLink(AppCopy.periodsTitle, destination: PeriodsView())
                    NavigationLink(AppCopy.setAsideTitle, destination: SetAsideView())
                }
            }
            .listSectionSpacing(.compact)
            .paperPage()
            // Also on the way back from a page, where a question may have been answered or set aside.
            // The first time, the outer onAppear does it, after seeding and attaching.
            .onAppear { if isSetUp { refreshReturn() } }
            .navigationDestination(item: $listening) { capture in
                if let episode = capture.episode { ListenView(episode: episode, capture: capture) }
            }
            // Leaving the listening page ends the listening; opening the story from it does not.
            .onChange(of: listening) { _, now in
                if now == nil { playback.pause() }
            }
            .wordsTitle(AppCopy.homeTitle, large: false)
            .toolbar {
                // The big button scrolls away with the page; recording stays one tap off.
                if heroIsAway {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: startRecording) {
                            Image(systemName: "mic.fill")
                                .accessibilityLabel(AppCopy.recordButton)
                        }
                        .tint(DesignTokens.ember)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .accessibilityLabel(AppCopy.settingsTitle)
                    }
                }
            }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(files: coordinator.files)
        }
        .sheet(item: $selectedCapture, onDismiss: sheetClosed) { capture in
            ConfirmView(
                capture: capture,
                row: ConfirmDraft.unfiledRow(
                    status: capture.transcriptionStatus,
                    transcript: capture.completedTranscript
                ),
                cachedOutcome: outcomes[capture.id],
                answeredPeriodID: selectedAnsweredPeriodID,
                savedDraft: drafts[capture.id]
            ) { outcome in
                outcomes[capture.id] = outcome
            } onFiled: { title in
                // comeup run 3 (C7): the pill and its haptic wait for the sheet to close.
                pendingFiledTitle = title
                drafts[capture.id] = nil
            } onDraft: { draft in
                drafts[capture.id] = draft
            } onDelete: {
                deleteAfterSheetID = capture.id
            }
        }
        .overlay(alignment: .top) {
            if let filedTitle {
                Label("\(AppCopy.filedLabel): \(filedTitle)", systemImage: "checkmark.circle.fill")
                    .lineLimit(1)
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, DesignTokens.Spacing.l)
                    .padding(.vertical, DesignTokens.Spacing.s)
                    .background(.regularMaterial, in: Capsule())
                    .padding(.horizontal, DesignTokens.Spacing.l)
                    .padding(.top, DesignTokens.Spacing.s)
                    .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : DesignTokens.Motion.change, value: filedTitle)
        .sensoryFeedback(.success, trigger: filedTitle) { _, new in new != nil }
        .task(id: filedTitle) {
            guard filedTitle != nil else { return }
            // A cancelled sleep means a newer title replaced this one: leave it showing.
            do { try await Task.sleep(for: .seconds(2.5)) } catch { return }
            filedTitle = nil
        }
        .confirmationDialog(
            AppCopy.deleteRecordingTitle,
            isPresented: Binding(get: { pendingDeleteID != nil }, set: { if !$0 { pendingDeleteID = nil } }),
            titleVisibility: .visible,
            presenting: pendingDeleteID
        ) { id in
            Button(AppCopy.deleteRecordingConfirm, role: .destructive) { deleteCapture(id) }
        } message: { _ in
            Text(AppCopy.deleteRecordingMessage)
        }
        .alert(AppCopy.deleteFailed, isPresented: $deleteFailed) {
            Button(AppCopy.okButton, role: .cancel) {}
        }
        .alert(AppCopy.startFailedTitle, isPresented: Binding(
            get: { coordinator.startFailure != nil },
            set: { if !$0 { coordinator.clearStartFailure() } }
        )) {
            Button(AppCopy.okButton, role: .cancel) {}
        } message: {
            Text(StartFailure.message(for: coordinator.startFailure ?? ""))
        }
        .alert(AppCopy.betterTranscriptsTitle, isPresented: $showingWhisperOffer) {
            Button(AppCopy.downloadOnWiFi) { WhisperModelManager.shared.requestDownload() }
            Button(AppCopy.notNow, role: .cancel) {}
        } message: {
            Text(AppCopy.betterTranscriptsOffer)
        }
        .onChange(of: selectedCapture) { _, newValue in
            if newValue == nil { considerWhisperOffer() }
        }
        .alert(AppCopy.micBlockedTitle, isPresented: $micBlocked) {
            Button(AppCopy.openSettings) {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
            Button(AppCopy.cancelButton, role: .cancel) {}
        } message: {
            Text(AppCopy.micDenied)
        }
        .onAppear {
            // Order matters: seed periods, then attach answers, then auto-present. Home is created
            // fresh after Stop, so autoPresentID is already set here; an episode answer must attach
            // before auto-present, or it would open a confirm sheet it should not get.
            try? DefaultPeriods.seedIfNeeded(modelContext, defaults: .standard)
            _ = try? AnswerAttacher.attachPending(in: modelContext)
            handleAutoPresent()
            if !(unfiledCaptures.isEmpty && episodes.isEmpty) { tourDone = true }
            considerWhisperOffer()
            isSetUp = true
            refreshReturn()
        }
        .onChange(of: autoPresentID) { _, _ in
            handleAutoPresent()
        }
        .onChange(of: coordinator.lastImport) { _, _ in
            _ = try? AnswerAttacher.attachPending(in: modelContext)
            refreshReturn()
        }
        // The file pass completes audio-only captures without setting lastImport.
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                _ = try? AnswerAttacher.attachPending(in: modelContext)
                refreshReturn()   // the day may have changed while Retold was in the background
            }
        }
    }

    private func railStretch(_ section: TimelineSection) -> LifeRail.Stretch {
        section.episodeIDs.isEmpty ? .open : .told
    }

    // MARK: - What comes back today

    private func returnCard(
        _ candidate: ReturnCandidate, periodsByID: [UUID: Period], episodesByID: [UUID: Episode]
    ) -> some View {
        var episode: Episode?
        var period: Period?
        switch candidate.subject {
        case .revisit(_, let id), .episodeQuestion(_, let id): episode = episodesByID[id]
        case .periodQuestion(_, let id): period = periodsByID[id]
        }
        return ReturnCard(candidate: candidate, episode: episode, period: period) { capture in
            playback.stop(deactivateSession: false)
            listening = capture
        } notToday: {
            putReturnAway()
        } setAside: {
            putReturnAway()
        }
    }

    private func refreshReturn() {
        #if DEBUG
        // The card repeats a story's title, which other flow checks tap, so the demo asks for it.
        if DemoMode.isActive, !ProcessInfo.processInfo.arguments.contains("-RetoldReturn") { return }
        #endif
        // Without the question history an answered question could be asked again: offer nothing.
        guard let questions = try? modelContext.fetch(FetchDescriptor<Question>()) else {
            returning = nil
            return
        }
        let library = ReturnLibrary(
            periods: periods, episodes: episodes,
            questions: questions, now: Date(), canPlay: playback.canPlay)
        let result = ReturnPicker.today(
            candidates: library.candidates, periods: library.periods,
            memory: loadReturnMemory(), now: Date(), calendar: .current)
        saveReturnMemory(result.memory)
        returning = result.candidate
    }

    private func putReturnAway() {
        var memory = loadReturnMemory()
        memory.dismissed = true
        saveReturnMemory(memory)
        withAnimation(reduceMotion ? nil : DesignTokens.Motion.change) { returning = nil }
    }

    /// The screenshot demo starts from no history every launch, so its Home is the same every time.
    private func loadReturnMemory() -> ReturnMemory {
        #if DEBUG
        if DemoMode.isActive { return demoReturnMemory }
        #endif
        return ReturnStore.load(from: .standard)
    }

    private func saveReturnMemory(_ memory: ReturnMemory) {
        #if DEBUG
        if DemoMode.isActive {
            demoReturnMemory = memory
            return
        }
        #endif
        ReturnStore.save(memory, to: .standard)
    }

    /// Hidden in the App Store screenshot demo (its Home shot is unchanged) unless -RetoldResume.
    private var showResume: Bool {
        #if DEBUG
        if DemoMode.isActive { return ProcessInfo.processInfo.arguments.contains("-RetoldResume") }
        #endif
        return true
    }

    /// The question, then the one red button in the middle of the lines. Only the button and its
    /// words take a tap, so a touch on the lines never starts a recording.
    private var recordHero: some View {
        VStack(spacing: DesignTokens.Spacing.s) {
            Text(AppCopy.homeGreeting)
                .font(.system(size: greetingSize, design: DesignTokens.wordsFontDesign))
                .tracking(-1)
                .foregroundStyle(DesignTokens.ink)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: greetingSize * 6.4)
                .accessibilityAddTraits(.isHeader)
            ZStack(alignment: .top) {
                RibbonView(shape: Ribbon.resting, lines: 31)
                    .frame(height: 176)
                    // The row ends at the page margin: fade there, or the lines look cut off.
                    .mask(LinearGradient(
                        stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.14),
                                .init(color: .black, location: 0.86), .init(color: .clear, location: 1)],
                        startPoint: .leading, endPoint: .trailing))
                Button(action: startRecording) {
                    VStack(spacing: DesignTokens.Spacing.l) {
                        Image(systemName: "mic")
                            .font(.system(size: 38))
                            .disc(100)
                            .contentShape(Circle())
                            .onScrollVisibilityChange(threshold: 0.3) { heroIsAway = !$0 }
                        Text(AppCopy.tapToRecord)
                            .font(.headline)
                            .foregroundStyle(DesignTokens.ember)
                            .contentShape(Rectangle())
                    }
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(AppCopy.recordButton)
                .padding(.top, 31)   // centres the 114 pt disc on the 176 pt band
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var showTour: Bool {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-RetoldTour") { return true }
        if DemoMode.isActive { return false }
        #endif
        return !tourDone && unfiledCaptures.isEmpty && episodes.isEmpty
    }

    private func isFileable(_ capture: Capture) -> Bool {
        switch ConfirmDraft.unfiledRow(status: capture.transcriptionStatus, transcript: capture.completedTranscript) {
        case .ready, .noTranscript: return true
        case .transcribing: return false
        }
    }

    private func resumeCard(_ capture: Capture) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.s) {
            Text(AppCopy.resumeTitle)
                .font(.title2)
                .fontDesign(DesignTokens.wordsFontDesign)
                .foregroundStyle(DesignTokens.ink)
            Text(AppCopy.resumeWaiting(unfiledCaptures.count))
                .font(.subheadline)
                .foregroundStyle(DesignTokens.soft)
            Button(AppCopy.finishFilingButton) { present(capture) }
                .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignTokens.Spacing.l)
        .paperCard()
    }

    private var tourCard: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.s) {
            Text(AppCopy.tourTitle)
                .font(.title2)
                .fontDesign(DesignTokens.wordsFontDesign)
                .foregroundStyle(DesignTokens.ink)
                .accessibilityAddTraits(.isHeader)
            Text("1. " + AppCopy.tourStep1)
            Text("2. " + AppCopy.tourStep2)
            Text("3. " + AppCopy.tourStep3)
            Button(AppCopy.tourDone) { tourDone = true }
                .buttonStyle(.bordered)
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignTokens.Spacing.l)
        .paperCard()
    }

    private func sheetClosed() {
        if let id = deleteAfterSheetID {
            deleteAfterSheetID = nil
            deleteCapture(id)
        }
        showPendingFiled()
        refreshReturn()   // filing may have answered today's question
    }

    private func showPendingFiled() {
        guard let title = pendingFiledTitle else { return }
        pendingFiledTitle = nil
        filedTitle = title
        AccessibilityNotification.Announcement("\(AppCopy.filedLabel): \(title)").post()
    }

    private func periodHeader(_ title: String, isEmpty: Bool) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(title)
                .font(.title2)
                .fontDesign(DesignTokens.wordsFontDesign)
                .foregroundStyle(DesignTokens.ink)
            if isEmpty {
                Text(AppCopy.noStoriesYet)
                    .font(.subheadline)
                    .foregroundStyle(DesignTokens.soft)
            }
        }
        .padding(.vertical, DesignTokens.Spacing.m)
        .accessibilityElement(children: .combine)
    }

    private func startRecording() {
        // Stop playback (deactivating) before the capture starts, while the phase is .idle.
        playback.stop()
        Task { @MainActor in
            await coordinator.startCapture(answering: nil)
            // A denied microphone used to do nothing visible.
            if case .blocked = coordinator.state.phase, coordinator.state.permission == .denied {
                micBlocked = true
            }
        }
    }

    @ViewBuilder
    private func unfiledRow(_ capture: Capture) -> some View {
        let state = ConfirmDraft.unfiledRow(
            status: capture.transcriptionStatus,
            transcript: capture.completedTranscript
        )
        switch state {
        case .transcribing:
            // Tappable: a recording whose transcript never arrives (no on-device speech for this
            // locale) must still be fileable with a typed title. ConfirmView handles this row.
            Button {
                present(capture)
            } label: {
                captureRow(capture, detail: AppCopy.transcribingLabel)
            }
            .buttonStyle(.pressable)
        case .ready(let excerpt):
            Button {
                present(capture)
            } label: {
                captureRow(capture, detail: excerpt)
            }
            .buttonStyle(.pressable)
        case .noTranscript:
            Button {
                present(capture)
            } label: {
                captureRow(capture, detail: AppCopy.noTranscriptLabel)
            }
            .buttonStyle(.pressable)
        }
    }

    private func captureRow(_ capture: Capture, detail: String) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(capture.createdAt.formatted(date: .abbreviated, time: .shortened))
            Text(detail)
                .foregroundStyle(DesignTokens.soft)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    @MainActor
    private func deleteCapture(_ id: UUID) {
        do {
            try CaptureDeleter.delete(
                captureID: id,
                activeCaptureID: coordinator.activeCaptureID,
                files: coordinator.files,
                in: modelContext.container
            )
            outcomes[id] = nil
            drafts[id] = nil
        } catch CaptureDeleteError.filed {
            // Attached since the swipe: the row has already left Unfiled.
        } catch {
            deleteFailed = true
        }
    }

    /// Computes the answered period once per presentation, never in the sheet closure.
    private func present(_ capture: Capture) {
        selectedAnsweredPeriodID = AnswerAttacher.answeredPeriodID(for: capture, in: modelContext)
        selectedCapture = capture
    }

    /// Once, after the first recording exists and no sheet is up; never in the screenshot demo, and
    /// not when the model is already here or asked for.
    private func considerWhisperOffer() {
        #if DEBUG
        if DemoMode.isActive { return }
        #endif
        guard !whisperOffered, selectedCapture == nil, !showingSettings,
              !(unfiledCaptures.isEmpty && episodes.isEmpty),
              WhisperModelManager.shared.state == .absent
        else { return }
        whisperOffered = true
        showingWhisperOffer = true
    }

    private func handleAutoPresent() {
        guard let id = autoPresentID else { return }
        defer { autoPresentID = nil }
        // An answer to an episode's question attaches first, so it never opens a confirm sheet.
        _ = try? AnswerAttacher.attachPending(in: modelContext)
        let wantedID = id
        var descriptor = FetchDescriptor<Capture>(
            predicate: #Predicate { $0.id == wantedID }
        )
        descriptor.fetchLimit = 1
        guard let captures = try? modelContext.fetch(descriptor),
              let capture = captures.first,
              capture.episode == nil
        else { return }

        switch ConfirmDraft.unfiledRow(
            status: capture.transcriptionStatus,
            transcript: capture.completedTranscript
        ) {
        case .ready, .noTranscript:
            present(capture)
        case .transcribing:
            break
        }
    }
}

/// A button that plays or pauses one capture. Disabled when its audio file is missing.
struct PlayPauseButton: View {
    let captureID: UUID
    /// The tap area; a large disc passes its own size.
    var size: CGFloat = 44

    @Environment(AudioPlayback.self) private var playback

    var body: some View {
        let isThisPlaying = playback.captureID == captureID && playback.isPlaying
        Button {
            if isThisPlaying {
                playback.pause()
            } else {
                playback.play(captureID)
            }
        } label: {
            Image(systemName: isThisPlaying ? "pause.fill" : "play.fill")
                .frame(minWidth: size, minHeight: size)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .disabled(!playback.canPlay(captureID))
        .accessibilityLabel(isThisPlaying ? AppCopy.pauseButton : AppCopy.playButton)
        .sensoryFeedback(.impact(weight: .light), trigger: isThisPlaying)
        // comeup run 2: a failed play is felt, not a dead tap (AudioPlayback announces it once).
        .sensoryFeedback(.error, trigger: playback.failureCount) { _, _ in playback.failedCaptureID == captureID }
    }
}

/// One episode in a list (R7b section 7.2), reused by the period, person and place pages.
struct EpisodeRow: View {
    let episode: Episode

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var firstCapture: Capture? {
        episode.captures.min { (a: Capture, b: Capture) -> Bool in
            (a.createdAt, a.id.uuidString) < (b.createdAt, b.id.uuidString)
        }
    }

    var body: some View {
        let facts = EpisodeFacts(episode: episode)
        NavigationLink(destination: EpisodeView(episode: episode)) {
            HStack(spacing: DesignTokens.Spacing.m) {
                if let capture = firstCapture, !dynamicTypeSize.isAccessibilitySize {
                    VoicePrintTile(captureID: capture.id)
                }
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    // comeup run 3 (F1): the story's own words in the serif face.
                    Text(facts.title ?? AppCopy.untitled)
                        .font(.title3)
                        .fontDesign(DesignTokens.wordsFontDesign)
                        .foregroundStyle(DesignTokens.ink)
                    // Verbatim user words, the same line the export prints; not a Confirmable.
                    if !episode.excerpt.isEmpty {
                        Text(episode.excerpt)
                            .font(.subheadline)
                            .fontDesign(DesignTokens.wordsFontDesign)
                            .foregroundStyle(DesignTokens.soft)
                            .lineLimit(1)
                    }
                    if let when = facts.whenDisplay {
                        Text(when)
                            .font(.subheadline)
                            .foregroundStyle(DesignTokens.soft)
                    }
                }
                Spacer()
                if let capture = firstCapture {
                    PlayPauseButton(captureID: capture.id)
                }
            }
        }
    }
}

extension Collection where Element == Episode {
    /// Newest first, by `(createdAt descending, id.uuidString)`.
    func newestFirst() -> [Episode] {
        sorted { (a: Episode, b: Episode) -> Bool in
            if a.createdAt != b.createdAt { return a.createdAt > b.createdAt }
            return a.id.uuidString < b.id.uuidString
        }
    }
}
