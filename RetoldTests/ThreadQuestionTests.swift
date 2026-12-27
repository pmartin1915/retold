import XCTest
@testable import Retold

@MainActor
final class ThreadQuestionTests: XCTestCase {
    private let transcript = CompletedTranscript.fixture(segments: [
        TranscriptSegment(text: "Every July we drove up to the lake house", start: 0, end: 4, isFinal: true),
        TranscriptSegment(text: "and the porch door banged every time.", start: 4, end: 8, isFinal: true),
    ])

    func testTheQuestionQuotesThePickedWords() throws {
        let offer = try XCTUnwrap(ThreadQuestion.offer(phrase: "porch door", line: 1, in: transcript, asks: []))
        XCTAssertEqual(offer.question.templateID, "thread.open")
        XCTAssertEqual(offer.question.text, "You said \u{201C}porch door\u{201D}. What else comes to mind?")
        let span = try XCTUnwrap(offer.question.slots.first)
        XCTAssertEqual(span.captureID, transcript.captureID)
        XCTAssertEqual(span.start, 4)
        XCTAssertNil(offer.existingQuestionID)
    }

    func testWordsNotInThatLineOrCarryingNothingAskNothing() {
        XCTAssertNil(ThreadQuestion.offer(phrase: "porch door", line: 0, in: transcript, asks: []))
        XCTAssertNil(ThreadQuestion.offer(phrase: "and the", line: 1, in: transcript, asks: []))
        XCTAssertNil(ThreadQuestion.offer(phrase: "porch door", line: 9, in: transcript, asks: []))
    }

    func testPickingTheSameWordsAgainReusesTheQuestion() throws {
        let id = UUID()
        let ask = AskRecord(questionID: id, templateID: "thread.open", cue: .event,
                            slotKey: SpanVerifier.phraseKey("porch door"), status: .answered, lastAskedAt: nil)
        let offer = try XCTUnwrap(ThreadQuestion.offer(phrase: "porch door", line: 1, in: transcript, asks: [ask]))
        XCTAssertEqual(offer.existingQuestionID, id)
    }

    func testPickStaysOneUnbrokenRun() {
        var pick = WordPick(line: "and the porch door banged")
        XCTAssertNil(pick.phrase)
        pick.tap(2)
        XCTAssertEqual(pick.phrase, "porch")
        pick.tap(4)
        XCTAssertEqual(pick.phrase, "porch door banged")
        pick.tap(3)
        XCTAssertEqual(pick.phrase, "door")
        pick.tap(3)
        XCTAssertNil(pick.phrase)
        pick.tap(99)
        XCTAssertNil(pick.phrase)
    }
}
