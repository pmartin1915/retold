import SwiftData
import SwiftUI

/// One place's page: its episodes, newest first. There is no place engine, so no questions.
struct PlaceView: View {
    let place: Place

    var body: some View {
        Group {
            if place.episodes.isEmpty {
                EmptyPage(title: AppCopy.emptyTitle, message: AppCopy.emptyPlaceMessage)
            } else {
                List {
                    Group {
                        ForEach(place.episodes.newestFirst()) { episode in
                            EpisodeRow(episode: episode)
                        }
                    }
                    .flatRows()
                }
                .listStyle(.plain)
            }
        }
        .paperPage()
        .wordsTitle(place.name)
    }
}
