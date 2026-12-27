import SwiftUI

/// Home's one thing coming back today: an old recording to hear again, or one question.
struct ReturnCard: View {
    let candidate: ReturnCandidate
    let episode: Episode?
    let period: Period?
    let listen: (Capture) -> Void
    /// Put away for today; it may come back another day.
    let notToday: () -> Void
    /// The question was set aside for good.
    let setAside: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.m) {
            switch candidate.subject {
            case .revisit(let captureID, _):
                if let episode, let capture = episode.captures.first(where: { $0.id == captureID }) {
                    revisit(capture, in: episode)
                }
            case .episodeQuestion(let offer, _):
                if let episode {
                    question(offer, about: EpisodeFacts(episode: episode).title ?? AppCopy.untitled, target: .episode(episode))
                }
            case .periodQuestion(let offer, _):
                if let period {
                    question(offer, about: period.title, target: .period(period))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignTokens.Spacing.l)
        .paperCard()
    }

    @ViewBuilder
    private func revisit(_ capture: Capture, in episode: Episode) -> some View {
        Eyebrow(AppCopy.returnHeader)
        // The user's own line leads, verbatim, and the title follows (Kimi's demo).
        if let line = ReturnQuote.line(from: capture.completedTranscript?.segments ?? []) {
            Text("\u{201C}\(line)\u{201D}")
                .font(.title3)
                .fontDesign(DesignTokens.wordsFontDesign)
                .lineLimit(4)
        }
        Text("\(EpisodeFacts(episode: episode).title ?? AppCopy.untitled) \u{00B7} \(capture.createdAt.formatted(date: .abbreviated, time: .omitted))")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        VoicePrintView(captureID: capture.id, lines: 9)
            .frame(height: 44)
        HStack(spacing: DesignTokens.Spacing.m) {
            Button {
                listen(capture)
            } label: {
                Label(AppCopy.hearAgain, systemImage: "play.fill").frame(minHeight: 32)
            }
            .buttonStyle(.bordered)
            .tint(Color("AccentColor"))
            notTodayButton
        }
    }

    @ViewBuilder
    private func question(_ offer: EngineOffer, about title: String, target: OfferTarget) -> some View {
        Eyebrow(AppCopy.returnQuestionHeader)
        Text(title)
            .font(.subheadline)
            .foregroundStyle(.secondary)
        OfferRow(offer: offer, target: target, onSetAside: setAside)
            .font(.title3)
        notTodayButton
    }

    private var notTodayButton: some View {
        Button(action: notToday) {
            Text(AppCopy.notToday).font(.body).frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .tint(.secondary)
    }
}

/// Listening back, full screen: the voice, the line being heard, then one question to go on from.
struct ListenView: View {
    let episode: Episode
    let capture: Capture

    @Environment(AudioPlayback.self) private var playback
    @State private var hasStarted = false

    var body: some View {
        let title = EpisodeFacts(episode: episode).title ?? AppCopy.untitled
        ScrollView {
            VStack(spacing: DesignTokens.Spacing.xl) {
                VStack(spacing: DesignTokens.Spacing.s) {
                    Text(title)
                        .font(.largeTitle.bold())
                        .fontDesign(DesignTokens.wordsFontDesign)
                        .accessibilityAddTraits(.isHeader)
                    Text(capture.createdAt.formatted(date: .long, time: .omitted))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                ListenPlayer(capture: capture)
                if let offer = QuestionEngine.queue(for: EpisodeState(episode: episode)).first {
                    OfferRow(offer: offer, target: .episode(episode))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .multilineTextAlignment(.leading)
                        .padding(DesignTokens.Spacing.l)
                        .paperCard()
                }
                NavigationLink(destination: EpisodeView(episode: episode)) {
                    Text(AppCopy.openStory).frame(minHeight: 44)
                }
            }
            .multilineTextAlignment(.center)
            .padding(DesignTokens.Spacing.l)
            .frame(maxWidth: .infinity)
        }
        .paperPage()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        // Hear it again was the tap that asked for sound. Once only: coming back from the story, or
        // the recording ending, must not start it again.
        .task {
            guard !hasStarted else { return }
            hasStarted = true
            playback.play(capture.id)
        }
    }
}

/// The part of the listening page that follows the playback clock, kept apart so a tick redraws
/// only this and never rebuilds the page's question.
private struct ListenPlayer: View {
    let capture: Capture

    @Environment(AudioPlayback.self) private var playback
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isLoaded: Bool { playback.captureID == capture.id }

    /// Only a finished transcript is shown as the user's words.
    private var currentLine: String? {
        guard let segments = capture.completedTranscript?.segments else { return nil }
        guard isLoaded else { return segments.first?.text }
        return segments.last { $0.start <= playback.currentTime }?.text ?? segments.first?.text
    }

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.xl) {
            VStack(spacing: DesignTokens.Spacing.s) {
                VoicePrintView(
                    captureID: capture.id, lines: 15,
                    progress: isLoaded ? playback.currentTime / max(playback.duration, 1) : 0
                )
                .frame(height: 120)
                .padding(.horizontal, -DesignTokens.Spacing.l)
                PlayPauseButton(captureID: capture.id)
                    .font(.title)
                    .frame(minWidth: 72, minHeight: 72)
                    .background(DesignTokens.paper, in: Circle())
                    .overlay(Circle().strokeBorder(Color("AccentColor"), lineWidth: 2))
                Text("\(ExportManifest.formatClock(isLoaded ? playback.currentTime : 0)) / \(ExportManifest.formatClock(capture.duration))")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("listenClock")
                if playback.failedCaptureID == capture.id {
                    Text(AppCopy.playbackFailed)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            if let currentLine {
                Text(currentLine)
                    .font(.title2)
                    .fontDesign(DesignTokens.wordsFontDesign)
                    .id(currentLine)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : DesignTokens.Motion.fade, value: currentLine)
    }
}
