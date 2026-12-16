import Foundation
import XCTest
@testable import Retold

/// Raw values of the shared value enums are persisted in SwiftData and in exports, so a rename is a
/// silent data break. These pin the strings. Written 2026-12-14 without a simulator: unverified
/// until the first CI run.
final class ValueTypesTests: XCTestCase {
    func testPersistedEnumRawValuesAreStable() {
        XCTAssertEqual([Origin.model, .deck, .user].map(\.rawValue), ["model", "deck", "user"])
        XCTAssertEqual([ConfirmStatus.proposed, .confirmed, .rejected].map(\.rawValue),
                       ["proposed", "confirmed", "rejected"])
        XCTAssertEqual([DetailKind.sensory, .people, .sequence, .emotion, .object].map(\.rawValue),
                       ["sensory", "people", "sequence", "emotion", "object"])
        XCTAssertEqual([CueKind.period, .event, .sensory, .people, .sequence].map(\.rawValue),
                       ["period", "event", "sensory", "people", "sequence"])
        XCTAssertEqual([QuestionStatus.open, .answered, .skipped, .retired].map(\.rawValue),
                       ["open", "answered", "skipped", "retired"])
        XCTAssertEqual([TranscriptionStatus.pending, .live, .fromFile, .complete, .failed].map(\.rawValue),
                       ["pending", "live", "fromFile", "complete", "failed"])
        XCTAssertEqual([ProposalKind.title, .period, .person, .place, .timeCue, .referent].map(\.rawValue),
                       ["title", "period", "person", "place", "timeCue", "referent"])
    }

    func testTranscriptSegmentAndCorrectionRoundTripThroughJSON() throws {
        let segment = TranscriptSegment(text: "We drove to the lake", start: 1.5, end: 4.25, isFinal: true)
        let correction = UserCorrection(id: UUID(), segmentIndex: 2, originalText: "lack", correctedText: "lake",
                                        createdAt: Date(timeIntervalSince1970: 1_700_000_000))
        let rejected = RejectedProposal(kind: .place, text: "Lake Wylie",
                                        rejectedAt: Date(timeIntervalSince1970: 1_700_000_100))
        XCTAssertEqual(try JSONDecoder().decode(TranscriptSegment.self, from: JSONEncoder().encode(segment)), segment)
        XCTAssertEqual(try JSONDecoder().decode(UserCorrection.self, from: JSONEncoder().encode(correction)), correction)
        XCTAssertEqual(try JSONDecoder().decode(RejectedProposal.self, from: JSONEncoder().encode(rejected)), rejected)
    }

    func testCaptureStatsKeepsItsCountsThroughJSONAndNeverCarriesWords() throws {
        var stats = CaptureStats(startedAt: Date(timeIntervalSince1970: 1_700_000_000),
                                 route: "BuiltInMic", inputFormat: "48000Hz 1ch")
        stats.buffers = 120
        stats.maxBufferGap = 1.4
        stats.gapsOverOneSecond = 1
        stats.firstFinalAfter = 2.5
        stats.engineRunningAfterConfigChange = [true, false]
        stats.transcriberCompleted = true

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(stats)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let back = try decoder.decode(CaptureStats.self, from: data)

        XCTAssertEqual(back.route, "BuiltInMic")
        XCTAssertEqual(back.buffers, 120)
        XCTAssertEqual(back.maxBufferGap, 1.4, accuracy: 0.0001)
        XCTAssertEqual(back.gapsOverOneSecond, 1)
        XCTAssertEqual(back.firstFinalAfter, 2.5)
        XCTAssertNil(back.firstVolatileAfter)
        XCTAssertEqual(back.engineRunningAfterConfigChange, [true, false])
        XCTAssertEqual(back.transcriberCompleted, true)
        // Diagnostics are counts and timings only (CaptureStats doc comment): no transcript text field.
        let keys = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any]).keys
        XCTAssertFalse(keys.contains("text") || keys.contains("transcript") || keys.contains("words"))
    }

    func testCaptureStatsLogKeepsThirtyCaptures() {
        XCTAssertEqual(CaptureStatsLog.keep, 30)
    }
}
