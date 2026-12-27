import Foundation

/// The lines in which the user said a name, verbatim, for that person's page (from Sonnet's demo).
struct SpokenLine: Identifiable {
    let id: String
    let text: String
    let episode: Episode
}

@MainActor
enum SpokenLines {
    /// Newest story first; whole-word matches only, by the same rule that verifies a quote.
    static func naming(_ name: String, in episodes: [Episode], limit: Int = 5) -> [SpokenLine] {
        var out: [SpokenLine] = []
        for episode in episodes.newestFirst() {
            for capture in episode.captures.sorted(by: { $0.createdAt < $1.createdAt }) {
                guard let transcript = capture.completedTranscript else { continue }
                for index in transcript.segments.indices
                where SpanVerifier.verify(name, in: transcript.window(index..<(index + 1))) != nil {
                    out.append(SpokenLine(id: "\(capture.id)|\(index)", text: transcript.segments[index].text,
                                          episode: episode))
                    if out.count == limit { return out }
                }
            }
        }
        return out
    }
}
