import XCTest
@testable import Retold

final class TranscriptLineTests: XCTestCase {
    /// The mark holds through the pause between two lines and never sits on both.
    func testTheMarkMovesWhenTheNextLineStarts() {
        let line = TranscriptSegment(text: "one", start: 2, end: 4, isFinal: true)
        XCTAssertFalse(line.isBeingHeard(at: 1.9, nextStart: 6))
        XCTAssertTrue(line.isBeingHeard(at: 2, nextStart: 6))
        XCTAssertTrue(line.isBeingHeard(at: 5.9, nextStart: 6))
        XCTAssertFalse(line.isBeingHeard(at: 6, nextStart: 6))
        XCTAssertTrue(line.isBeingHeard(at: 60, nextStart: .infinity))
    }
}
