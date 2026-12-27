import Foundation
import SwiftData
import XCTest
@testable import Retold

@MainActor
final class ReturnPickerTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_900_000_000)
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func offer(_ templateID: String = "event.else") throws -> EngineOffer {
        let template = try XCTUnwrap(QuestionDeck.template(id: templateID))
        return EngineOffer(question: try TemplateAssembler.assemble(template, slots: []), existingQuestionID: nil)
    }

    private func period(_ id: UUID, captures: Int = 0, order: Int = 0, visited: Date? = nil) -> NudgePeriod {
        NudgePeriod(key: .period(id), captureCount: captures, detailCount: 0,
                    lastVisitedAt: visited, startAge: nil, sortOrder: order)
    }

    private func revisit(in period: UUID) -> ReturnCandidate {
        ReturnCandidate(subject: .revisit(captureID: UUID(), episodeID: UUID()),
                        period: .period(period), createdAt: now.addingTimeInterval(-10 * 86_400))
    }

    private func ask(in period: UUID) throws -> ReturnCandidate {
        ReturnCandidate(subject: .periodQuestion(try offer("period.else"), periodID: period),
                        period: .period(period), createdAt: now.addingTimeInterval(-20 * 86_400))
    }

    func testFirstOfferIsARecordingEvenWhenAnEmptyPeriodOutscoresIt() throws {
        let full = UUID(), empty = UUID()
        let old = revisit(in: full)
        let result = ReturnPicker.today(
            candidates: [try ask(in: empty), old],
            periods: [period(empty), period(full, captures: 4, order: 1, visited: now)],
            memory: ReturnMemory(), now: now, calendar: utc)
        XCTAssertEqual(result.candidate, old)
        XCTAssertEqual(result.memory.currentKey, old.key)
    }

    func testThePickHoldsAllDayAndChangesTheNext() throws {
        let a = UUID(), b = UUID()
        let candidates = [revisit(in: a), try ask(in: b)]
        let periods = [period(a, captures: 1), period(b, order: 1)]
        let first = ReturnPicker.today(candidates: candidates, periods: periods,
                                       memory: ReturnMemory(), now: now, calendar: utc)
        let later = ReturnPicker.today(candidates: candidates.reversed(), periods: periods,
                                       memory: first.memory, now: now.addingTimeInterval(60), calendar: utc)
        XCTAssertEqual(later.candidate, first.candidate)
        XCTAssertEqual(later.memory, first.memory)

        let tomorrow = ReturnPicker.today(candidates: candidates, periods: periods,
                                          memory: first.memory, now: now.addingTimeInterval(86_400), calendar: utc)
        XCTAssertEqual(tomorrow.candidate, candidates[1], "A question follows a recording")
    }

    func testPuttingItAwayOrAnsweringItMeansNothingMoreToday() throws {
        let a = UUID(), b = UUID()
        let candidates = [revisit(in: a), try ask(in: b)]
        let periods = [period(a, captures: 1), period(b, order: 1)]
        let first = ReturnPicker.today(candidates: candidates, periods: periods,
                                       memory: ReturnMemory(), now: now, calendar: utc)
        var putAway = first.memory
        putAway.dismissed = true
        XCTAssertNil(ReturnPicker.today(candidates: candidates, periods: periods,
                                        memory: putAway, now: now, calendar: utc).candidate)
        // Gone from the library (answered, deleted): not replaced by another the same day.
        XCTAssertNil(ReturnPicker.today(candidates: [candidates[1]], periods: periods,
                                        memory: first.memory, now: now, calendar: utc).candidate)
    }

    /// Over a month, a library with empty periods still brings every old recording back.
    func testEmptyPeriodsDoNotStarveOldRecordings() throws {
        let full = UUID(), other = UUID(), empties = [UUID(), UUID(), UUID(), UUID()]
        let old = [revisit(in: full), revisit(in: full), revisit(in: other)]
        let candidates = old + (try empties.map { try ask(in: $0) })
        let periods = [period(full, captures: 5, visited: now), period(other, captures: 5, order: 1, visited: now)]
            + empties.enumerated().map { period($1, order: $0 + 2) }
        var memory = ReturnMemory()
        var seen: [String] = []
        for day in 0..<30 {
            let result = ReturnPicker.today(candidates: candidates, periods: periods, memory: memory,
                                            now: now.addingTimeInterval(Double(day) * 86_400), calendar: utc)
            memory = result.memory
            seen.append(try XCTUnwrap(result.candidate).key)
        }
        XCTAssertEqual(Set(seen), Set(candidates.map(\.key)))
    }

    /// Sol review 2026-12-27: a library with stories in one period only went silent after one offer.
    func testASinglePeriodKeepsBringingThingsBack() {
        let only = UUID()
        let candidates = [revisit(in: only), revisit(in: only)]
        var memory = ReturnMemory()
        var seen: [String] = []
        for day in 0..<4 {
            let result = ReturnPicker.today(candidates: candidates, periods: [period(only, captures: 2)],
                                            memory: memory, now: now.addingTimeInterval(Double(day) * 86_400),
                                            calendar: utc)
            memory = result.memory
            if let key = result.candidate?.key { seen.append(key) }
        }
        XCTAssertEqual(seen.count, 4)
        XCTAssertEqual(Set(seen), Set(candidates.map(\.key)))
    }

    func testEmptyLibraryOffersNothingAndRemembersNothing() {
        let result = ReturnPicker.today(candidates: [], periods: [], memory: ReturnMemory(), now: now, calendar: utc)
        XCTAssertNil(result.candidate)
        XCTAssertEqual(result.memory, ReturnMemory())
    }

    func testMemorySurvivesDefaults() throws {
        let suite = "return-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        XCTAssertEqual(ReturnStore.load(from: defaults), ReturnMemory())
        var memory = ReturnMemory()
        memory.currentKey = "revisit|x"
        memory.pickedAt = now
        memory.lastPeriodID = UUID()
        memory.offeredAt = ["revisit|x": now]
        ReturnStore.save(memory, to: defaults)
        XCTAssertEqual(ReturnStore.load(from: defaults), memory)
    }

    // MARK: ReturnLibrary

    func testLibraryLeavesOutRecentAndUnplayableRecordings() throws {
        let container = try RetoldSchema.makeInMemoryContainer()
        let context = container.mainContext
        let childhood = Period(title: "Early childhood", sortOrder: 0, createdAt: now)
        context.insert(childhood)

        func story(_ title: String, daysAgo: Double) throws -> Episode {
            let created = now.addingTimeInterval(-daysAgo * 86_400)
            let capture = Capture(audioFileName: "\(title).m4a", duration: 5, createdAt: created)
            context.insert(capture)
            try capture.completeTranscript([TranscriptSegment(text: "we sat on the porch", start: 0, end: 3, isFinal: true)])
            let episode = Episode(typedTitle: title, createdAt: created)
            context.insert(episode)
            episode.captures.append(capture)
            episode.period = childhood
            return episode
        }
        let old = try story("old", daysAgo: 9)
        let recent = try story("recent", daysAgo: 0)
        let silent = try story("silent", daysAgo: 9)
        try context.save()
        let missing = try XCTUnwrap(silent.captures.first).id

        let library = ReturnLibrary(periods: [childhood], episodes: [old, recent, silent], questions: [],
                                    now: now, canPlay: { $0 != missing })
        let revisits = library.candidates.filter(\.isRevisit)
        XCTAssertEqual(revisits.map(\.kind), [.revisit(captureID: try XCTUnwrap(old.captures.first).id)])
        // One question per story and one for the period, never a pile.
        XCTAssertEqual(library.candidates.filter { !$0.isRevisit }.count, 4)
        XCTAssertEqual(library.periods.count, 1)
        XCTAssertEqual(library.periods.first?.captureCount, 3)
    }
}
