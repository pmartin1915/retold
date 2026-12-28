import Foundation
import SwiftData
import SwiftUI

/// R6b recorder: status, elapsed time, live text, Stop, and Resume while interrupted
/// (comeup run 2: one primary action in thumb reach; comeup run 3: recording capsule, the live
/// words as the screen's body, and StoryCue's record ring as Stop).
struct RecorderView: View {
    let coordinator: CaptureCoordinator
    /// Anchor for the once-a-second redraw only; the displayed time is accumulated audio time.
    @State private var tickAnchor = Date()
    /// Seconds recorded in earlier .recording stretches (an interruption closes one).
    @State private var accumulated: TimeInterval = 0
    /// When the current .recording stretch began; nil while starting, interrupted or stopping.
    @State private var runningSince: Date?
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// R7b: the question this capture answers, fetched once on appear. Hidden when not found.
    @State private var answeringText: String?

    private var isInterrupted: Bool {
        if case .interrupted = coordinator.state.phase { return true }
        return false
    }

    private var isRecording: Bool {
        if case .recording = coordinator.state.phase { return true }
        return false
    }

    private var isStarting: Bool {
        if case .starting = coordinator.state.phase { return true }
        return false
    }

    private var isStopping: Bool {
        if case .stopping = coordinator.state.phase { return true }
        return false
    }

    /// One value per visible phase, so phase changes animate the status capsule.
    private var phaseKey: Int {
        if isStarting { return 0 }
        if isRecording { return 1 }
        if isInterrupted { return 2 }
        if isStopping { return 3 }
        return 4
    }

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.m) {
            if coordinator.state.answering == nil {
                Wordmark().frame(maxWidth: .infinity, alignment: .leading)
            } else if dynamicTypeSize >= .xxLarge {
                // A fixed window that scrolls: the question must not push the live words off the
                // screen, and they (layoutPriority 1) must not squeeze the question to nothing.
                ScrollView { answeringHeader }
                    .frame(height: 125)
                    .accessibilityIdentifier("answeringWindow")
            } else {
                answeringHeader
            }
            // The state in words, then the clock as the headline.
            statusLine
            TimelineView(.periodic(from: tickAnchor, by: 1)) { context in
                Text(elapsed(at: context.date))
                    .font(.largeTitle.monospacedDigit())
                    .fontDesign(DesignTokens.wordsFontDesign)
                    .foregroundStyle(DesignTokens.ink)
            }
            // comeup run 3: the live words fill the middle of the screen; only this child reads them.
            LiveTranscript(coordinator: coordinator)
                .layoutPriority(1)
            if coordinator.lengthWarning {
                Text(AppCopy.lengthWarning)
                    .font(.footnote)
                    .foregroundStyle(DesignTokens.warningInk)
                    .padding(DesignTokens.Spacing.s)
                    .frame(maxWidth: .infinity)
                    .background(DesignTokens.warningFill, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.card))
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.top, DesignTokens.Spacing.s)
        .animation(reduceMotion ? nil : DesignTokens.Motion.fade, value: phaseKey)
        .animation(reduceMotion ? nil : DesignTokens.Motion.fade, value: coordinator.lengthWarning)
        // Stop is the screen's one primary action, in thumb reach; Resume joins it while paused.
        .primaryActionBar {
            VStack(spacing: DesignTokens.Spacing.s) {
                if isInterrupted {
                    Button {
                        Task { @MainActor in coordinator.send(.tapResume) }
                    } label: {
                        Label(AppCopy.resumeButton, systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .primaryAction()
                }
                stopControl
            }
            .frame(maxWidth: .infinity)
            .background { pageFade }
        }
        .onAppear {
            loadAnsweringText()
            syncClock()
        }
        .onChange(of: coordinator.state.phase) { _, _ in
            syncClock()
            // A sighted user sees the label change; VoiceOver users need it spoken.
            if isInterrupted {
                AccessibilityNotification.Announcement(AppCopy.pausedLabel).post()
            } else if isStopping {
                AccessibilityNotification.Announcement(AppCopy.savingLabel).post()
            }
        }
        .onChange(of: coordinator.lengthWarning) { _, warning in
            if warning { AccessibilityNotification.Announcement(AppCopy.lengthWarning).post() }
        }
    }

    /// The words fade into the page above Stop. The system's own edge blur is only as wide as the
    /// words, so it showed as a paler box.
    private var pageFade: some View {
        Rectangle()
            .fill(DesignTokens.canvas)
            .mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                        .frame(height: DesignTokens.Spacing.l)
                    Color.black
                }
            }
        .padding(.top, -DesignTokens.Spacing.l)
        .padding(.horizontal, -DesignTokens.Spacing.l)
        .ignoresSafeArea(edges: .bottom)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var answeringHeader: some View {
        VStack(spacing: DesignTokens.Spacing.xs) {
            // At the largest text sizes the question itself takes the space.
            if !dynamicTypeSize.isAccessibilitySize {
                Text(AppCopy.answeringLabel)
                    .font(.footnote)
                    .foregroundStyle(DesignTokens.soft)
            }
            if let answeringText {
                Text(answeringText)
                    .font(.title3)
                    .fontDesign(DesignTokens.wordsFontDesign)
                    .foregroundStyle(DesignTokens.ink)
                    .accessibilityIdentifier("answeringQuestion")
            }
            Text(AppCopy.reinstatement)
                .font(.footnote)
                .foregroundStyle(DesignTokens.soft)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)   // whole lines, never "..."
    }

    private var statusLine: some View {
        HStack(spacing: DesignTokens.Spacing.s) {
            if isRecording {
                Image(systemName: "circle.fill")
                    .font(.caption2)
                    .symbolEffect(.breathe.plain, options: .repeating, isActive: !reduceMotion)
                    .accessibilityHidden(true)
            } else if isInterrupted {
                Image(systemName: "pause.fill")
                    .accessibilityHidden(true)
            }
            Text(statusWord)
        }
        .font(.subheadline.weight(.bold))
        .foregroundStyle(isRecording ? DesignTokens.ember : DesignTokens.soft)
        .accessibilityElement(children: .combine)
    }

    /// Stop, in the lines where Record was. Only the disc and its word take a tap. A spinner means
    /// no audio is being captured: the engine is starting or the file is being saved.
    private var stopControl: some View {
        VStack(spacing: DesignTokens.Spacing.xs) {
            ZStack(alignment: .top) {
                // Decoration gives way to the words at the largest text sizes.
                if !dynamicTypeSize.isAccessibilitySize {
                    RibbonView(shape: Ribbon.resting, lines: 31)
                        .frame(height: 140)
                        .padding(.horizontal, -DesignTokens.Spacing.l)
                }
                // Always available while recording or interrupted; either way it saves the capture.
                Button {
                    Task { @MainActor in coordinator.send(.tapStop) }
                } label: {
                    VStack(spacing: DesignTokens.Spacing.s) {
                        Group {
                            if isStarting || isStopping {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "stop.fill").font(.system(size: 34))
                            }
                        }
                        .disc(92)
                        .contentShape(Circle())
                        Text(AppCopy.stopButton)
                            .font(.headline)
                            .foregroundStyle(DesignTokens.ember)
                            .contentShape(Rectangle())
                    }
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(AppCopy.stopButton)
                .disabled(isStopping || isStarting)
                .padding(.top, dynamicTypeSize.isAccessibilitySize ? 0 : 17)   // centres the 105 pt disc on the 140 pt band
            }
            // Audio and journal are written to disk as you record, so the screen says so while true.
            // Hidden, not removed, the rest of the time: Stop must not move under a thumb.
            Text(AppCopy.keptOnPhoneLabel)
                .font(.footnote)
                .foregroundStyle(DesignTokens.soft)
                .multilineTextAlignment(.center)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)   // a small phone needs the room for the words
                .opacity(isRecording || isInterrupted ? 1 : 0)
                .accessibilityHidden(!(isRecording || isInterrupted))
        }
    }

    private var statusWord: String {
        if isInterrupted { return AppCopy.pausedLabel }
        if isStarting { return AppCopy.startingLabel }
        if isStopping { return AppCopy.savingLabel }
        return AppCopy.recordingLabel
    }

    /// Counts time only while the phase is .recording, so the clock matches the saved file.
    private func syncClock() {
        if isRecording {
            if runningSince == nil { runningSince = Date() }
        } else if let since = runningSince {
            accumulated += Date().timeIntervalSince(since)
            runningSince = nil
        }
    }

    private func loadAnsweringText() {
        guard let id = coordinator.state.answering else { return }
        var descriptor = FetchDescriptor<Question>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        if let question = try? modelContext.fetch(descriptor).first {
            answeringText = QuestionText.display(question)
        }
    }

    private func elapsed(at now: Date) -> String {
        let live = runningSince.map { now.timeIntervalSince($0) } ?? 0
        let total = Int(accumulated + live)
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}

/// The live words while recording (comeup run 3, findings C1/C19). Only this view reads the live
/// text, so a volatile result redraws it and not the clock or the controls. Settled words are
/// primary; the tentative tail, which the recognizer may still revise, is secondary. The scroll
/// stays pinned to the newest words as the text grows.
private struct LiveTranscript: View {
    let coordinator: CaptureCoordinator

    var body: some View {
        let settled = coordinator.liveFinalText
        let tentative = coordinator.liveVolatileText
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.s) {
                if settled.isEmpty && tentative.isEmpty {
                    Text(AppCopy.liveTextPlaceholder)
                        .foregroundStyle(DesignTokens.soft)
                }
                if !settled.isEmpty {
                    Text(settled)
                        .foregroundStyle(DesignTokens.ink)
                }
                if !tentative.isEmpty {
                    Text(tentative)
                        .foregroundStyle(DesignTokens.soft)
                }
            }
            .font(.title2)
            .fontDesign(DesignTokens.wordsFontDesign)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, DesignTokens.Spacing.s)
        }
        .defaultScrollAnchor(.bottom, for: .sizeChanges)
        .scrollEdgeEffectHidden(true, for: .bottom)   // RecorderView.pageFade does this job
        .frame(maxHeight: .infinity)
    }
}
