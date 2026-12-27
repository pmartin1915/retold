import SwiftData
import SwiftUI

/// The People list (R7b section 7.5).
struct PeopleView: View {
    @Query(sort: \Person.name) private var people: [Person]

    var body: some View {
        Group {
            if people.isEmpty {
                EmptyPage(title: AppCopy.noPeopleTitle, message: AppCopy.noPeopleMessage)
            } else {
                List {
                    ForEach(people) { person in
                        NavigationLink(person.name, destination: PersonView(person: person))
                    }
                    .paperRows()
                }
            }
        }
        .paperPage()
        .navigationTitle(AppCopy.peopleHeader)
        .navigationBarTitleDisplayMode(.large)
    }
}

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
                        Section {
                            ForEach(person.episodes.newestFirst()) { episode in
                                EpisodeRow(episode: episode)
                            }
                        }
                        let lines = SpokenLines.naming(person.name, in: person.episodes)
                        if !lines.isEmpty {
                            EyebrowSection(AppCopy.inYourWords) {
                                ForEach(lines) { line in
                                    NavigationLink(destination: EpisodeView(episode: line.episode)) {
                                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                                            Text("\u{201C}\(line.text)\u{201D}")
                                                .fontDesign(DesignTokens.wordsFontDesign)
                                            Text(EpisodeFacts(episode: line.episode).title ?? AppCopy.untitled)
                                                .font(.subheadline)
                                                .foregroundStyle(DesignTokens.soft)
                                        }
                                    }
                                }
                            }
                        }
                        OfferSection(offers: offers, target: .person(person), folded: !person.episodes.isEmpty)
                    }
                    .paperRows()
                }
            }
        }
        .paperPage()
        .navigationTitle(person.name)
        .navigationBarTitleDisplayMode(.large)
    }
}
