import Foundation

/// "Say more about this" (from the 2026-12-27 demo round): the user picks a few of their own words
/// in a story, and the deck asks about exactly those words. No model: the phrase passes
/// SpanVerifier like every other slot, so a question can only quote what was said.
enum ThreadQuestion {
    /// The question for `phrase`, picked in line `line` of `transcript`. nil when the words cannot
    /// carry a question ("and the"), or are not in that line.
    static func offer(
        phrase: String, line: Int, in transcript: CompletedTranscript, asks: [AskRecord]
    ) -> EngineOffer? {
        guard transcript.segments.indices.contains(line),
              let span = SpanVerifier.verify(phrase, in: transcript.window(line..<(line + 1)))
        else { return nil }
        let templateID = QuestionEngine.referentTemplateID(for: span, asks: asks)
        guard let template = QuestionDeck.template(id: templateID),
              let question = try? TemplateAssembler.assemble(template, slots: [span])
        else { return nil }
        let key = SpanVerifier.phraseKey(span.text)
        let existing = asks.first { $0.templateID == templateID && $0.slotKey == key }
        return EngineOffer(question: question, existingQuestionID: existing?.questionID)
    }
}

/// The words of one line and the run of them the user has picked. A run is always unbroken, so what
/// is quoted is what was said.
struct WordPick: Equatable, Sendable {
    let words: [String]
    private(set) var picked: ClosedRange<Int>?

    init(line: String) {
        words = line.split(whereSeparator: \.isWhitespace).map(String.init)
    }

    /// Outside the run: stretch it to that word. Inside: start again from that word. The only
    /// picked word: clear it.
    mutating func tap(_ index: Int) {
        guard words.indices.contains(index) else { return }
        guard let run = picked else {
            picked = index...index
            return
        }
        if run == index...index {
            picked = nil
        } else if run.contains(index) {
            picked = index...index
        } else {
            picked = min(run.lowerBound, index)...max(run.upperBound, index)
        }
    }

    func isPicked(_ index: Int) -> Bool { picked?.contains(index) ?? false }

    var phrase: String? { picked.map { words[$0].joined(separator: " ") } }
}
