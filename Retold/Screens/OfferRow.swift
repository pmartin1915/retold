import SwiftData
import SwiftUI

/// One engine offer with its two actions (R7b section 7.1). Shows `offer.question.text`, never
/// `Question.text`. A throw from either action shows a short alert, and the row stays.
struct OfferRow: View {
    let offer: EngineOffer
    let target: OfferTarget
    /// False where the user chose the question themselves (ThreadView).
    var canSetAside = true
    var onSetAside: () -> Void = {}

    @Environment(\.modelContext) private var modelContext
    @Environment(AudioPlayback.self) private var playback
    @Environment(CaptureCoordinator.self) private var coordinator
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var micBlocked = false
    @State private var saveFailed = false

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.s) {
            // comeup run 3 (F1): questions in the serif face, as StoryCue sets them.
            Text(offer.question.text)
                .font(.title3)
                .fontDesign(DesignTokens.wordsFontDesign)
                .foregroundStyle(DesignTokens.ink)
            // Side by side, or one above the other at the largest text sizes.
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: DesignTokens.Spacing.s))
                : AnyLayout(HStackLayout(spacing: DesignTokens.Spacing.l))
            layout {
                // comeup run 2: 44 pt tap height (house style rule 4); the frame sits inside the label.
                Button {
                    answerNow()
                } label: {
                    // A plain stack: a List gives a Label a fixed icon column, which cut the words
                    // off at the largest text sizes. There the words take the whole width.
                    HStack(spacing: DesignTokens.Spacing.s) {
                        if !dynamicTypeSize.isAccessibilitySize {
                            Image(systemName: "mic").accessibilityHidden(true)
                        }
                        Text(AppCopy.answerNow)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, DesignTokens.Spacing.l)
                    .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? DesignTokens.Spacing.s : 0)
                    .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : nil, minHeight: 44)
                    .background(DesignTokens.action, in: RoundedRectangle(cornerRadius: 22))
                    .contentShape(RoundedRectangle(cornerRadius: 22))
                }
                // .dontRemember does nothing on broad.open (Question.record), as on the confirm screen.
                if canSetAside, offer.question.templateID != "broad.open" {
                    Button {
                        notThisOne()
                    } label: {
                        Text(AppCopy.notThisOne).frame(minHeight: 44).contentShape(Rectangle())
                    }
                }
            }
            .buttonStyle(.borderless)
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
        .alert(AppCopy.saveFailedTitle, isPresented: $saveFailed) {
            Button(AppCopy.okButton, role: .cancel) {}
        } message: {
            Text(AppCopy.saveFailedMessage)
        }
    }

    private func answerNow() {
        playback.stop()
        let id: UUID
        do {
            id = try QuestionActions.prepareAnswer(offer, target: target, in: modelContext)
        } catch {
            saveFailed = true
            return
        }
        let coordinator = coordinator
        Task { @MainActor in
            await coordinator.startCapture(answering: id)
            if case .blocked = coordinator.state.phase, coordinator.state.permission == .denied {
                micBlocked = true
            }
        }
    }

    private func notThisOne() {
        do {
            try QuestionActions.notThisOne(offer, target: target, in: modelContext)
            onSetAside()
        } catch {
            saveFailed = true
        }
    }
}

/// One question on its own quiet card.
struct QuestionCard: View {
    let offer: EngineOffer
    let target: OfferTarget
    var onSetAside: () -> Void = {}

    var body: some View {
        OfferRow(offer: offer, target: target, onSetAside: onSetAside)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DesignTokens.Spacing.l)
            .background(DesignTokens.wash, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.card))
    }
}

/// A page's questions, in the engine's queue order: the first on a card, the rest folded under it.
/// Rows for a flat List; nothing when the queue is empty.
struct OfferSection: View {
    let offers: [EngineOffer]
    let target: OfferTarget

    var body: some View {
        if let first = offers.first {
            QuestionCard(offer: first, target: target)
                .listRowSeparator(.hidden)
            if offers.count > 1 {
                DisclosureGroup(AppCopy.moreQuestions) {
                    ForEach(Array(offers.dropFirst().enumerated()), id: \.offset) { _, offer in
                        OfferRow(offer: offer, target: target)
                    }
                }
            }
        }
    }
}
