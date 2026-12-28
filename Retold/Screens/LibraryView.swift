import SwiftData
import SwiftUI

/// Everything told so far, by period, person or place (Astra's layout, 2026-12-28).
struct LibraryView: View {
    private enum Shelf: Hashable { case periods, people, places }

    @Query(sort: \Period.sortOrder) private var periods: [Period]
    @Query(sort: \Episode.createdAt, order: .reverse) private var episodes: [Episode]
    @Query(sort: \Person.name) private var people: [Person]
    @Query(sort: \Place.name) private var places: [Place]

    @State private var shelf = Shelf.periods

    var body: some View {
        NavigationStack {
            List {
                Group {
                    Picker(AppCopy.libraryTitle, selection: $shelf) {
                        Text(AppCopy.periodsTitle).tag(Shelf.periods)
                        Text(AppCopy.peopleHeader).tag(Shelf.people)
                        Text(AppCopy.placesTitle).tag(Shelf.places)
                    }
                    .pickerStyle(.segmented)
                    .listRowSeparator(.hidden)
                    switch shelf {
                    case .periods: periodRows
                    case .people: peopleRows
                    case .places: placeRows
                    }
                    Eyebrow(AppCopy.questionsHeader)
                        .padding(.top, DesignTokens.Spacing.l)
                        .accessibilityAddTraits(.isHeader)
                    NavigationLink(AppCopy.themesTitle, destination: ThemesView())
                    NavigationLink(AppCopy.setAsideTitle, destination: SetAsideView())
                }
                .flatRows()
            }
            .listStyle(.plain)
            .paperPage()
            .wordsTitle(AppCopy.libraryTitle)
        }
    }

    @ViewBuilder
    private var periodRows: some View {
        ForEach(periods) { period in
            NavigationLink(destination: PeriodView(period: period)) {
                ShelfRow(title: period.title, episodes: period.episodes.newestFirst(),
                         whenEmpty: AppCopy.noStoriesYet, symbol: "plus")
            }
        }
        NavigationLink(AppCopy.editPeriods, destination: PeriodsView())
        let loose = episodes.filter { $0.period == nil }
        if !loose.isEmpty {
            Eyebrow(AppCopy.noPeriod)
                .padding(.top, DesignTokens.Spacing.l)
                .accessibilityAddTraits(.isHeader)
            ForEach(loose) { EpisodeRow(episode: $0) }
        }
    }

    @ViewBuilder
    private var peopleRows: some View {
        if people.isEmpty {
            nothing(AppCopy.noPeopleTitle, AppCopy.noPeopleMessage, symbol: "person")
        }
        ForEach(people) { person in
            NavigationLink(destination: PersonView(person: person)) {
                ShelfRow(title: person.name, episodes: person.episodes.newestFirst(),
                         whenEmpty: nil, symbol: "person")
            }
        }
    }

    @ViewBuilder
    private var placeRows: some View {
        if places.isEmpty {
            nothing(AppCopy.noPlacesTitle, AppCopy.noPlacesMessage, symbol: "mappin.and.ellipse")
        }
        ForEach(places) { place in
            NavigationLink(destination: PlaceView(place: place)) {
                ShelfRow(title: place.name, episodes: place.episodes.newestFirst(),
                         whenEmpty: nil, symbol: "mappin.and.ellipse")
            }
        }
    }

    private func nothing(_ title: String, _ message: String, symbol: String) -> some View {
        ContentUnavailableView {
            Label(title, systemImage: symbol)
        } description: {
            Text(message)
        }
        .listRowSeparator(.hidden)
    }
}

/// A period, person or place: the print of its newest story, its name, and what is in it by title.
private struct ShelfRow: View {
    let title: String
    let episodes: [Episode]
    let whenEmpty: String?
    let symbol: String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var detail: String? {
        if episodes.isEmpty { return whenEmpty }
        return episodes.map { EpisodeFacts(episode: $0).title ?? AppCopy.untitled }.joined(separator: ", ")
    }

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.m) {
            if !dynamicTypeSize.isAccessibilitySize {
                if let capture = episodes.first?.firstCapture {
                    VoicePrintTile(captureID: capture.id)
                } else {
                    Image(systemName: symbol)
                        .foregroundStyle(Color("AccentColor"))
                        .frame(width: 56, height: 56)
                        .background(DesignTokens.wash, in: Circle())
                        .accessibilityHidden(true)
                }
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Text(title)
                    .font(.title3)
                    .fontDesign(DesignTokens.wordsFontDesign)
                    .foregroundStyle(DesignTokens.ink)
                if let detail {
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(DesignTokens.soft)
                        .lineLimit(1)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
