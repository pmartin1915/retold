import SwiftData
import SwiftUI

/// One person's page: the person engine's open questions, then their episodes, newest first.
struct PersonView: View {
    let person: Person

    var body: some View {
        let offers = QuestionEngine.queue(for: PersonState(person: person))
        Group {
            if offers.isEmpty && person.episodes.isEmpty {
                EmptyPage(title: AppCopy.emptyTitle, message: AppCopy.emptyPersonMessage)
            } else {
                List {
                    Group {
                        // comeup run 3 (C13): the stories first, then the questions.
                        ForEach(person.episodes.newestFirst()) { episode in
                            EpisodeRow(episode: episode)
                        }
                        let lines = SpokenLines.naming(person.name, in: person.episodes)
                        if !lines.isEmpty {
                            Eyebrow(AppCopy.inYourWords)
                                .padding(.top, DesignTokens.Spacing.l)
                                .accessibilityAddTraits(.isHeader)
                            ForEach(lines) { line in
                                NavigationLink(destination: EpisodeView(episode: line.episode)) {
                                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                                        Text("\u{201C}\(line.text)\u{201D}")
                                            .fontDesign(DesignTokens.wordsFontDesign)
                                            .foregroundStyle(DesignTokens.ink)
                                        Text(EpisodeFacts(episode: line.episode).title ?? AppCopy.untitled)
                                            .font(.subheadline)
                                            .foregroundStyle(DesignTokens.soft)
                                    }
                                }
                            }
                        }
                        OfferSection(offers: offers, target: .person(person))
                    }
                    .flatRows()
                }
                .listStyle(.plain)
            }
        }
        .paperPage()
        .wordsTitle(person.name)
    }
}
