import SwiftData
import SwiftUI

/// The episode page (R7b section 7.5): confirmed facts, open questions, and the recordings with
/// their verbatim transcripts. Every fact is read through EpisodeFacts.
struct EpisodeView: View {
    let episode: Episode

    @Environment(AudioPlayback.self) private var playback
    @State private var thread: Thread?
    @State private var person: Person?
    @State private var place: Place?

    /// The line opened in ThreadView.
    private struct Thread: Identifiable {
        let transcript: CompletedTranscript
        let line: Int
        var id: String { "\(transcript.captureID)|\(line)" }
    }

    var body: some View {
        let facts = EpisodeFacts(episode: episode)
        List {
            Group {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.s) {
                    // comeup run 2: the full title wraps here; the inline nav title may truncate.
                    Text(facts.title ?? AppCopy.untitled)
                        .font(.largeTitle)
                        .fontDesign(DesignTokens.wordsFontDesign)
                        .foregroundStyle(DesignTokens.ink)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("storyTitle")
                    factLines(facts)
                }
                .listRowSeparator(.hidden)
                ForEach(sortedCaptures) { capture in
                    captureBlock(capture)
                }
                .listRowSeparator(.hidden)
                // The user's own voice and words come before the questions.
                OfferSection(offers: QuestionEngine.queue(for: EpisodeState(episode: episode)), target: .episode(episode))
            }
            .flatRows()
        }
        .listStyle(.plain)
        .navigationDestination(item: $person) { PersonView(person: $0) }
        .navigationDestination(item: $place) { PlaceView(place: $0) }
        // The title stays the navigation title (back buttons and VoiceOver use it), but the bar
        // shows nothing: the wrapping header above is the one visible title (comeup run 3, C11).
        .paperPage()
        .navigationTitle(facts.title ?? AppCopy.untitled)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        .sheet(item: $thread) { ThreadView(episode: episode, transcript: $0.transcript, line: $0.line) }
    }

    private var sortedCaptures: [Capture] {
        episode.captures.sorted { (a: Capture, b: Capture) -> Bool in
            (a.createdAt, a.id.uuidString) < (b.createdAt, b.id.uuidString)
        }
    }

    /// Where the story belongs, as lines of text; the people and the place open their pages.
    @ViewBuilder
    private func factLines(_ facts: EpisodeFacts) -> some View {
        let context = [facts.period?.title, facts.whenDisplay].compactMap { $0 }.joined(separator: " \u{00B7} ")
        if !context.isEmpty {
            Text(context)
                .font(.subheadline)
                .foregroundStyle(DesignTokens.soft)
        }
        if !facts.people.isEmpty || facts.place != nil {
            WordFlow(spacing: DesignTokens.Spacing.m) {
                ForEach(facts.people, id: \.id) { ref in
                    if let found = episode.people.first(where: { $0.id == ref.id }) {
                        factButton(ref.name, symbol: "person") { person = found }
                    }
                }
                if let ref = facts.place, let found = episode.place {
                    factButton(ref.name, symbol: "mappin.and.ellipse") { place = found }
                }
            }
            .buttonStyle(.borderless)
        }
        ForEach(Array(facts.details.enumerated()), id: \.offset) { _, text in
            Text("\u{201C}\(text)\u{201D}")
                .italic()
                .fontDesign(DesignTokens.wordsFontDesign)
                .foregroundStyle(DesignTokens.soft)
        }
    }

    private func factButton(_ name: String, symbol: String, open: @escaping () -> Void) -> some View {
        Button(action: open) {
            // Not a Label: in a List its icon column is as wide as a row's.
            HStack(spacing: DesignTokens.Spacing.xs) {
                Image(systemName: symbol).accessibilityHidden(true)
                Text(name)
            }
                .font(.subheadline.weight(.medium))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
    }

    @ViewBuilder
    private func captureBlock(_ capture: Capture) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.s) {
            // An answer says what it answers, or it reads as a second, unexplained telling.
            if let id = capture.answersQuestionID, let question = episode.questions.first(where: { $0.id == id }) {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    Eyebrow(AppCopy.answeredLabel)
                    Text(QuestionText.display(question))
                        .font(.subheadline)
                }
                .accessibilityElement(children: .combine)
            }
            Text("\(capture.createdAt.formatted(date: .abbreviated, time: .shortened)) \u{00B7} \(ExportManifest.formatClock(capture.duration))")
                .font(.subheadline)
                .foregroundStyle(DesignTokens.soft)
            if playback.canPlay(capture.id) {
                PlayerRow(captureID: capture.id, duration: capture.duration)
            } else {
                Text(AppCopy.audioMissing)
                    .foregroundStyle(DesignTokens.soft)
            }
            transcript(capture)
        }
    }

    @ViewBuilder
    private func transcript(_ capture: Capture) -> some View {
        switch CaptureTranscriptState.of(status: capture.transcriptionStatus, segments: capture.transcript) {
        case .transcribing:
            Text(AppCopy.transcribingLabel)
                .foregroundStyle(DesignTokens.soft)
        case .none:
            Text(AppCopy.noTranscript)
                .foregroundStyle(DesignTokens.soft)
        case .segments(let segments):
            // Each line is tap-to-seek; the one being heard is marked.
            Eyebrow(AppCopy.inYourWords)
                .padding(.top, DesignTokens.Spacing.s)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(segments.enumerated()), id: \.offset) { index, segment in
                HStack(alignment: .top, spacing: 0) {
                    TranscriptLine(
                        captureID: capture.id, segment: segment,
                        nextStart: index + 1 < segments.count ? segments[index + 1].start : .infinity
                    )
                    if let transcript = capture.completedTranscript {
                        Button {
                            thread = Thread(transcript: transcript, line: index)
                        } label: {
                            Image(systemName: "plus.bubble")
                                .foregroundStyle(DesignTokens.soft)
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("\(AppCopy.threadTitle): \(segment.text)")
                    }
                }
            }
        }
    }
}

/// comeup run 2: the play button, scrubber and clock. Only this view reads `currentTime`, so the
/// 4 Hz playback tick redraws one row, not the whole story page. At accessibility text sizes the
/// clock moves under the scrubber so the slider keeps its width.
private struct PlayerRow: View {
    let captureID: UUID
    let duration: TimeInterval

    @Environment(AudioPlayback.self) private var playback
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let isLoaded = playback.captureID == captureID
        let clock = "\(ExportManifest.formatClock(isLoaded ? playback.currentTime : 0)) / \(ExportManifest.formatClock(duration))"
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: DesignTokens.Spacing.m) {
                PlayPauseButton(captureID: captureID, size: 50)
                    .font(.title3)
                    .tint(DesignTokens.sea)
                    .background(DesignTokens.onSea, in: Circle())
                slider(isLoaded: isLoaded, clock: clock)
                if !dynamicTypeSize.isAccessibilitySize { clockText(clock) }
            }
            if dynamicTypeSize.isAccessibilitySize { clockText(clock) }
            if playback.failedCaptureID == captureID {
                Text(AppCopy.playbackFailed)
                    .font(.footnote)
                    .foregroundStyle(DesignTokens.onSea)
            }
        }
        .buttonStyle(.borderless)
        .tint(DesignTokens.seaLine)
        .padding(DesignTokens.Spacing.m)
        .padding(.bottom, 52)
        .background(alignment: .bottom) {
            VoicePrintView(
                captureID: captureID, lines: 19, color: DesignTokens.seaLine,
                progress: isLoaded ? playback.currentTime / max(playback.duration, 1) : 0
            )
            .frame(height: 60)
        }
        .background(DesignTokens.sea)
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.card))
    }

    private func slider(isLoaded: Bool, clock: String) -> some View {
        Slider(
            value: Binding(
                get: { isLoaded ? playback.currentTime : 0 },
                set: { value in
                    if playback.captureID == captureID {
                        playback.seek(to: value)
                    } else {
                        playback.play(captureID, from: value)
                    }
                }
            ),
            in: 0...max(duration, 1)
        )
        .disabled(duration <= 0)
        .accessibilityLabel(AppCopy.playbackPosition)
        .accessibilityValue(clock)
    }

    private func clockText(_ clock: String) -> some View {
        Text(clock)
            .font(.footnote.monospacedDigit())
            .foregroundStyle(DesignTokens.onSea)
            .accessibilityHidden(true)
    }
}

/// One transcript line: tap to hear from here, and marked while it is the one being heard, so
/// listening back reads along. Its own view, so the 4 Hz tick redraws lines and not the page.
private struct TranscriptLine: View {
    let captureID: UUID
    let segment: TranscriptSegment
    let nextStart: TimeInterval

    @Environment(AudioPlayback.self) private var playback
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let isCurrent = playback.captureID == captureID
            && segment.isBeingHeard(at: playback.currentTime, nextStart: nextStart)
        Button {
            playback.play(captureID, from: segment.start)
        } label: {
            Text(segment.text)
                .font(.title3)
                .fontDesign(DesignTokens.wordsFontDesign)
                .foregroundStyle(DesignTokens.ink)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(DesignTokens.Spacing.s)
            // A wash and an edge bar, so the mark does not rest on colour alone.
            .background(alignment: .leading) {
                if isCurrent {
                    RoundedRectangle(cornerRadius: DesignTokens.Spacing.s)
                        .fill(DesignTokens.wash)
                        .overlay(alignment: .leading) {
                            Capsule().fill(DesignTokens.ember).frame(width: 3).padding(.vertical, DesignTokens.Spacing.s)
                        }
                }
            }
            .contentShape(Rectangle())
            .animation(reduceMotion ? nil : DesignTokens.Motion.fade, value: isCurrent)
        }
        .buttonStyle(.borderless)
        .padding(.horizontal, -DesignTokens.Spacing.s)
        .disabled(!playback.canPlay(captureID))   // comeup 4 (Sol F6): no dead seek when the audio is gone
        .accessibilityLabel("\(ExportManifest.formatClock(segment.start)), \(segment.text)")
        .accessibilityHint(AppCopy.seekHint)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}

extension TranscriptSegment {
    /// The line stays marked through the pause after it, until the next one starts.
    func isBeingHeard(at time: TimeInterval, nextStart: TimeInterval) -> Bool {
        time >= start && time < nextStart
    }
}
