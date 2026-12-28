import SwiftData
import SwiftUI

/// The episode page (R7b section 7.5): confirmed facts, open questions, and the recordings with
/// their verbatim transcripts. Every fact is read through EpisodeFacts.
struct EpisodeView: View {
    let episode: Episode

    @Environment(AudioPlayback.self) private var playback
    @State private var thread: Thread?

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
                // comeup run 2: the full title wraps here; the inline nav title may truncate.
                Section {
                    Text(facts.title ?? AppCopy.untitled)
                        .font(.title)
                        .fontDesign(DesignTokens.wordsFontDesign)
                        .foregroundStyle(DesignTokens.ink)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("storyTitle")
                    if hasFacts(facts) {
                        factRows(facts)
                    }
                }
                // The user's own voice and words come before the questions (screenshot 04-story had
                // them below the fold under five offers).
                EyebrowSection(AppCopy.recordingsHeader) {
                    ForEach(sortedCaptures) { capture in
                        captureBlock(capture)
                    }
                }
                // comeup run 2, V5 (Perry's pick): the questions fold into one row under the recordings.
                let offers = QuestionEngine.queue(for: EpisodeState(episode: episode))
                if !offers.isEmpty {
                    Section {
                        DisclosureGroup("\(AppCopy.questionsHeader) (\(offers.count))") {
                            ForEach(Array(offers.enumerated()), id: \.offset) { _, offer in
                                OfferRow(offer: offer, target: .episode(episode))
                            }
                        }
                    }
                }
            }
            .paperRows()
        }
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

    private func hasFacts(_ facts: EpisodeFacts) -> Bool {
        facts.period != nil || facts.whenDisplay != nil || facts.place != nil
            || !facts.people.isEmpty || !facts.details.isEmpty
    }

    @ViewBuilder
    private func factRows(_ facts: EpisodeFacts) -> some View {
        if let period = facts.period {
            LabeledContent(AppCopy.periodHeader, value: period.title)
        }
        if let when = facts.whenDisplay {
            LabeledContent(AppCopy.whenHeader, value: when)
        }
        // comeup run 3 (C10): a place or a person says which it is before anyone taps it.
        if let ref = facts.place, let place = episode.place {
            NavigationLink(destination: PlaceView(place: place)) {
                Label(ref.name, systemImage: "mappin.and.ellipse")
            }
        }
        ForEach(facts.people, id: \.id) { ref in
            if let person = episode.people.first(where: { $0.id == ref.id }) {
                NavigationLink(destination: PersonView(person: person)) {
                    Label(ref.name, systemImage: "person")
                }
            }
        }
        ForEach(Array(facts.details.enumerated()), id: \.offset) { _, text in
            Label {
                Text("\u{201C}\(text)\u{201D}")
                    .italic()
                    .fontDesign(DesignTokens.wordsFontDesign)
            } icon: {
                Image(systemName: "quote.opening")
            }
            .foregroundStyle(DesignTokens.soft)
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
            // comeup run 3 (C9): each line is tap-to-seek, so its time carries the accent as the cue;
            // the words are primary text in the serif face, leading-aligned under each other.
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
            VoicePrintView(
                captureID: captureID, lines: 19, color: DesignTokens.seaLine,
                progress: isLoaded ? playback.currentTime / max(playback.duration, 1) : 0
            )
            .frame(height: 64)
            .padding(.horizontal, -DesignTokens.Spacing.m)
            if dynamicTypeSize.isAccessibilitySize {
                HStack {
                    PlayPauseButton(captureID: captureID)
                    slider(isLoaded: isLoaded, clock: clock)
                }
                clockText(clock)
            } else {
                HStack {
                    PlayPauseButton(captureID: captureID)
                    slider(isLoaded: isLoaded, clock: clock)
                    clockText(clock)
                }
            }
            if playback.failedCaptureID == captureID {
                Text(AppCopy.playbackFailed)
                    .font(.footnote)
                    .foregroundStyle(DesignTokens.onSea)
            }
        }
        .buttonStyle(.borderless)
        .tint(DesignTokens.onSea)
        .padding(DesignTokens.Spacing.m)
        .background(DesignTokens.sea, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.card))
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
            HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.m) {
                Text(ExportManifest.formatClock(segment.start))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.tint)
                Text(segment.text)
                    .fontDesign(DesignTokens.wordsFontDesign)
                    // Color.primary, not .primary: inside a borderless button .primary
                    // resolves to the button's tint (seen in run 3's first screenshots).
                    .foregroundStyle(DesignTokens.ink)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(DesignTokens.Spacing.s)
            // A wash and an edge bar, so the mark does not rest on colour alone.
            .background(alignment: .leading) {
                if isCurrent {
                    RoundedRectangle(cornerRadius: DesignTokens.Spacing.s)
                        .fill(TintShapeStyle().opacity(0.12))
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
