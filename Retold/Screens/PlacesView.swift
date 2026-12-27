import SwiftData
import SwiftUI

/// The Places list (R7b section 7.5).
struct PlacesView: View {
    @Query(sort: \Place.name) private var places: [Place]

    var body: some View {
        Group {
            if places.isEmpty {
                EmptyPage(title: AppCopy.noPlacesTitle, message: AppCopy.noPlacesMessage)
            } else {
                List {
                    ForEach(places) { place in
                        NavigationLink(place.name, destination: PlaceView(place: place))
                    }
                    .paperRows()
                }
            }
        }
        .paperPage()
        .navigationTitle(AppCopy.placesTitle)
        .navigationBarTitleDisplayMode(.large)
    }
}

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
                        Section {
                            ForEach(place.episodes.newestFirst()) { episode in
                                EpisodeRow(episode: episode)
                            }
                        }
                    }
                    .paperRows()
                }
            }
        }
        .paperPage()
        .navigationTitle(place.name)
        .navigationBarTitleDisplayMode(.large)
    }
}
