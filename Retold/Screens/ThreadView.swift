import SwiftUI

/// One line of a story, opened up: tap the words to say more about, then answer out loud.
struct ThreadView: View {
    let episode: Episode
    let transcript: CompletedTranscript
    let line: Int

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pick: WordPick

    init(episode: Episode, transcript: CompletedTranscript, line: Int) {
        self.episode = episode
        self.transcript = transcript
        self.line = line
        _pick = State(initialValue: WordPick(line: transcript.segments[line].text))
    }

    private var offer: EngineOffer? {
        guard let phrase = pick.phrase else { return nil }
        return ThreadQuestion.offer(
            phrase: phrase, line: line, in: transcript, asks: episode.questions.map { AskRecord($0) })
    }

    var body: some View {
        let offer = offer
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                    Text(AppCopy.threadHint)
                        .font(.subheadline)
                        .foregroundStyle(DesignTokens.soft)
                    WordFlow(spacing: DesignTokens.Spacing.xs) {
                        ForEach(pick.words.indices, id: \.self) { index in
                            word(index)
                        }
                    }
                    Group {
                        if let offer {
                            OfferRow(offer: offer, target: .episode(episode), canSetAside: false)
                                .id(offer.question.text)
                                .padding(DesignTokens.Spacing.l)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .paperCard()
                        } else if pick.phrase != nil {
                            Text(AppCopy.threadNeedsMore)
                                .font(.subheadline)
                                .foregroundStyle(DesignTokens.soft)
                        }
                    }
                    .transition(.opacity)
                }
                .padding(DesignTokens.Spacing.l)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .paperPage()
            .navigationTitle(AppCopy.threadTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(AppCopy.cancelButton) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .sensoryFeedback(.selection, trigger: pick)
    }

    private func word(_ index: Int) -> some View {
        let picked = pick.isPicked(index)
        return Button {
            withAnimation(reduceMotion ? nil : DesignTokens.Motion.change) { pick.tap(index) }
        } label: {
            Text(pick.words[index])
                .font(.title3)
                .fontDesign(DesignTokens.wordsFontDesign)
                .underline(picked)
                .foregroundStyle(picked ? DesignTokens.onAccent : DesignTokens.ink)
                .padding(.horizontal, DesignTokens.Spacing.s)
                .frame(minWidth: 44, minHeight: 44)
                .background {
                    if picked {
                        RoundedRectangle(cornerRadius: DesignTokens.Spacing.s).fill(Color("AccentColor"))
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(picked ? .isSelected : [])
    }
}

/// Left-to-right wrapping, like text.
private struct WordFlow: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(subviews, width: proposal.width ?? .infinity).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let origins = arrange(subviews, width: bounds.width).origins
        for (subview, origin) in zip(subviews, origins) {
            subview.place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                          proposal: ProposedViewSize(width: bounds.width, height: nil))
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> (size: CGSize, origins: [CGPoint]) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: width.isFinite ? width : nil, height: nil))
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return (CGSize(width: widest, height: y + rowHeight), origins)
    }
}
