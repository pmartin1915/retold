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
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.s) {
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
    }

    private func header(_ title: String, symbol: String) -> some View {
        HStack(spacing: DesignTokens.Spacing.s) {
            Image(systemName: symbol)
                .font(.caption.weight(.bold))
                .foregroundStyle(Color("AccentColor"))
                .accessibilityHidden(true)
            Eyebrow(title)
            Spacer()
            notTodayButton
        }
    }

    /// The deep card: the whole of it plays. The user's own line leads, verbatim, then the title.
    @ViewBuilder
    private func revisit(_ capture: Capture, in episode: Episode) -> some View {
        let line = ReturnQuote.line(from: capture.completedTranscript?.segments ?? [])
        let title = EpisodeFacts(episode: episode).title ?? AppCopy.untitled
        let about = "\(title) \u{00B7} \(capture.createdAt.formatted(date: .abbreviated, time: .omitted))"
        header(AppCopy.returnHeader, symbol: "clock.arrow.circlepath")
        Button {
            listen(capture)
        } label: {
            HStack(alignment: .top, spacing: DesignTokens.Spacing.m) {
                Image(systemName: "play.fill")
                    .font(.title3)
                    .foregroundStyle(DesignTokens.sea)
                    .frame(width: 50, height: 50)
                    .background(DesignTokens.onSea, in: Circle())
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.s) {
                    if let line {
                        Text("\u{201C}\(line)\u{201D}")
                            .font(.title3)
                            .fontDesign(DesignTokens.wordsFontDesign)
                            .lineLimit(4)
                    }
                    Text(about)
                        .font(.subheadline)
                }
                .foregroundStyle(DesignTokens.onSea)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(DesignTokens.Spacing.l)
            .padding(.bottom, 44)
            .background(alignment: .bottom) {
                VoicePrintView(captureID: capture.id, lines: 19, color: DesignTokens.seaLine)
                    .frame(height: 56)
            }
            .background(DesignTokens.sea)
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.card))
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(AppCopy.hearAgain)
        .accessibilityValue([line, about].compactMap { $0 }.joined(separator: ". "))
    }

    @ViewBuilder
    private func question(_ offer: EngineOffer, about title: String, target: OfferTarget) -> some View {
        header(AppCopy.returnQuestionHeader, symbol: "bubble.left")
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.s) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(DesignTokens.soft)
            OfferRow(offer: offer, target: target, onSetAside: setAside)
                .font(.title3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignTokens.Spacing.l)
        .background(DesignTokens.wash, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.card))
    }

    private var notTodayButton: some View {
        Button(action: notToday) {
            Text(AppCopy.notToday).font(.subheadline).frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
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
                        .font(.largeTitle)
                        .fontDesign(DesignTokens.wordsFontDesign)
                        .foregroundStyle(DesignTokens.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(capture.createdAt.formatted(date: .long, time: .omitted))
                        .font(.subheadline)
                        .foregroundStyle(DesignTokens.soft)
                }
                ListenPlayer(capture: capture)
                if let offer = QuestionEngine.queue(for: EpisodeState(episode: episode)).first {
                    OfferRow(offer: offer, target: .episode(episode))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .multilineTextAlignment(.leading)
                        .padding(DesignTokens.Spacing.l)
                        .background(DesignTokens.wash, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.card))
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
                ZStack {
                    VoicePrintView(
                        captureID: capture.id, lines: 31,
                        progress: isLoaded ? playback.currentTime / max(playback.duration, 1) : 0
                    )
                    .frame(height: 200)
                    .padding(.horizontal, -DesignTokens.Spacing.l)
                    PlayPauseButton(captureID: capture.id, size: 100)
                        .font(.system(size: 38))
                        .tint(.white)
                        .disc(100)
                }
                Text("\(ExportManifest.formatClock(isLoaded ? playback.currentTime : 0)) / \(ExportManifest.formatClock(capture.duration))")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(DesignTokens.soft)
                    .accessibilityIdentifier("listenClock")
                if playback.failedCaptureID == capture.id {
                    Text(AppCopy.playbackFailed)
                        .font(.footnote)
                        .foregroundStyle(DesignTokens.soft)
                }
            }
            if let currentLine {
                Text(currentLine)
                    .font(.title2)
                    .fontDesign(DesignTokens.wordsFontDesign)
                    .foregroundStyle(DesignTokens.ink)
                    .id(currentLine)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : DesignTokens.Motion.fade, value: currentLine)
    }
}
