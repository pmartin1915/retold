import CryptoKit
import Foundation
import SwiftData

// The "bring you back" half of PLAN section 2: at most one thing a day on Home, either an old
// recording to hear again or one question. NudgePicker (R4) scores the periods; this file builds
// its inputs from the library, remembers what was offered, and keeps the day's pick stable.
// In-app only: no notification, no permission. Nothing here counts or grades the user.

/// One thing Home could offer today.
struct ReturnCandidate: Equatable, Sendable {
    enum Subject: Equatable, Sendable {
        case revisit(captureID: UUID, episodeID: UUID)
        case episodeQuestion(EngineOffer, episodeID: UUID)
        case periodQuestion(EngineOffer, periodID: UUID)
    }

    let subject: Subject
    let period: PeriodKey
    let createdAt: Date

    var kind: NudgeItemKind {
        switch subject {
        case .revisit(let captureID, _): return .revisit(captureID: captureID)
        case .episodeQuestion(_, let id), .periodQuestion(_, let id): return .question(id)
        }
    }

    /// Stable across renders and launches. A question's key carries its template and slot, so an
    /// answered question is never silently replaced by the next one the same day.
    var key: String {
        switch subject {
        case .revisit(let captureID, _):
            return "revisit|\(captureID.uuidString)"
        case .episodeQuestion(let offer, let id):
            return "episode|\(id.uuidString)|\(Self.signature(offer))"
        case .periodQuestion(let offer, let id):
            return "period|\(id.uuidString)|\(Self.signature(offer))"
        }
    }

    var isRevisit: Bool {
        if case .revisit = subject { return true }
        return false
    }

    private static func signature(_ offer: EngineOffer) -> String {
        // Hashed: keys are kept in UserDefaults, and the user's own words stay in the library.
        let slot = offer.question.slots.first.map { SpanVerifier.phraseKey($0.text) } ?? ""
        let digest = SHA256.hash(data: Data("\(offer.question.templateID)|\(slot)".utf8))
        return digest.prefix(8).map { String(format: "%02x", $0) }.joined()
    }
}

/// What was offered, and when. Kept in UserDefaults: it is about the app's behaviour, not a memory,
/// so it stays out of the store and out of the export.
struct ReturnMemory: Codable, Equatable, Sendable {
    var currentKey: String?
    var pickedAt: Date?
    var dismissed = false
    var lastPeriodID: UUID?
    var lastWasUnfiled = false
    var lastWasRevisit: Bool?
    var offeredAt: [String: Date] = [:]
    var periodOfferedAt: [String: Date] = [:]

    var lastPeriod: PeriodKey? {
        if let lastPeriodID { return .period(lastPeriodID) }
        return lastWasUnfiled ? .unfiled : nil
    }

    static func periodKey(_ key: PeriodKey) -> String {
        switch key {
        case .period(let id): return id.uuidString
        case .unfiled: return "unfiled"
        }
    }
}

enum ReturnPicker {
    /// A recording made this recently is not something to come back to yet.
    static let minimumRevisitAge: TimeInterval = 2 * 86_400

    /// Today's offer. The day's pick holds until the calendar day changes: put away, answered or
    /// deleted means nothing more today. Pure; the caller stores the returned memory.
    static func today(
        candidates: [ReturnCandidate],
        periods: [NudgePeriod],
        memory: ReturnMemory,
        now: Date,
        calendar: Calendar
    ) -> (candidate: ReturnCandidate?, memory: ReturnMemory) {
        if let pickedAt = memory.pickedAt,
           !NudgePicker.isDue(cadence: .daily, lastNudgeAt: pickedAt, now: now, calendar: calendar) {
            guard !memory.dismissed, let key = memory.currentKey else { return (nil, memory) }
            return (candidates.first { $0.key == key }, memory)
        }

        // A period offered recently counts as visited, or two empty periods would take turns for
        // ever and an old recording would never come up.
        let seen = periods.map { period -> NudgePeriod in
            let offered = memory.periodOfferedAt[ReturnMemory.periodKey(period.key)]
            return NudgePeriod(
                key: period.key,
                captureCount: period.captureCount,
                detailCount: period.detailCount,
                lastVisitedAt: [period.lastVisitedAt, offered].compactMap { $0 }.max(),
                startAge: period.startAge,
                sortOrder: period.sortOrder
            )
        }
        func pick(_ pool: [ReturnCandidate], avoiding last: PeriodKey?) -> ReturnCandidate? {
            let items = pool.map {
                NudgeItem(kind: $0.kind, period: $0.period, createdAt: $0.createdAt,
                          lastOfferedAt: memory.offeredAt[$0.key])
            }
            let choice = NudgePicker.pick(items: items, periods: seen, lastPeriod: last, now: now)
            return choice.flatMap { item in pool.first { $0.kind == item.kind } }
        }

        // Take turns between listening back and asking (PLAN section 2: revisiting is as much the
        // product as asking). The first ever offer is a recording when there is one.
        let wantRevisit = !(memory.lastWasRevisit ?? false)
        let preferred = candidates.filter { $0.isRevisit == wantRevisit }
        // NudgePicker never offers the same period twice running. When every candidate is in that one
        // period, the last fallback lets it come round again; otherwise it would go silent for good.
        guard let chosen = pick(preferred, avoiding: memory.lastPeriod)
            ?? pick(candidates, avoiding: memory.lastPeriod)
            ?? pick(preferred, avoiding: nil)
            ?? pick(candidates, avoiding: nil)
        else { return (nil, memory) }

        var next = memory
        next.currentKey = chosen.key
        next.pickedAt = now
        next.dismissed = false
        next.lastWasRevisit = chosen.isRevisit
        switch chosen.period {
        case .period(let id):
            next.lastPeriodID = id
            next.lastWasUnfiled = false
        case .unfiled:
            next.lastPeriodID = nil
            next.lastWasUnfiled = true
        }
        // Forget anything no longer in the library, so the record cannot grow without end.
        let liveKeys = Set(candidates.map(\.key))
        next.offeredAt = memory.offeredAt.filter { liveKeys.contains($0.key) }
        next.offeredAt[chosen.key] = now
        let livePeriods = Set(periods.map { ReturnMemory.periodKey($0.key) })
        next.periodOfferedAt = memory.periodOfferedAt.filter { livePeriods.contains($0.key) }
        next.periodOfferedAt[ReturnMemory.periodKey(chosen.period)] = now
        return (chosen, next)
    }
}

/// The library as ReturnPicker reads it.
@MainActor
struct ReturnLibrary {
    let candidates: [ReturnCandidate]
    let periods: [NudgePeriod]

    /// `canPlay` keeps a recording whose audio is gone from being offered.
    init(periods: [Period], episodes: [Episode], questions: [Question], now: Date,
         canPlay: (UUID) -> Bool) {
        var candidates: [ReturnCandidate] = []
        for episode in episodes {
            let key = episode.period.map { PeriodKey.period($0.id) } ?? .unfiled
            for capture in episode.captures
            where now.timeIntervalSince(capture.createdAt) >= ReturnPicker.minimumRevisitAge && canPlay(capture.id) {
                candidates.append(ReturnCandidate(
                    subject: .revisit(captureID: capture.id, episodeID: episode.id),
                    period: key, createdAt: capture.createdAt))
            }
            for offer in QuestionEngine.queue(for: EpisodeState(episode: episode)).prefix(1) {
                candidates.append(ReturnCandidate(
                    subject: .episodeQuestion(offer, episodeID: episode.id),
                    period: key, createdAt: episode.createdAt))
            }
        }
        for period in periods {
            for offer in QuestionEngine.queue(for: PeriodState(period: period, questions: questions)).prefix(1) {
                candidates.append(ReturnCandidate(
                    subject: .periodQuestion(offer, periodID: period.id),
                    period: .period(period.id), createdAt: period.createdAt))
            }
        }
        self.candidates = candidates

        var nudgePeriods = periods.map { period in
            Self.nudgePeriod(
                key: .period(period.id), episodes: period.episodes,
                asked: questions.filter { $0.period?.id == period.id }.compactMap(\.lastAskedAt),
                sortOrder: period.sortOrder)
        }
        let loose = episodes.filter { $0.period == nil }
        if !loose.isEmpty {
            nudgePeriods.append(Self.nudgePeriod(key: .unfiled, episodes: loose, asked: [], sortOrder: Int.max))
        }
        self.periods = nudgePeriods
    }

    private static func nudgePeriod(key: PeriodKey, episodes: [Episode], asked: [Date], sortOrder: Int) -> NudgePeriod {
        let captures = episodes.flatMap(\.captures)
        let dates = captures.map(\.createdAt) + asked
            + episodes.flatMap(\.questions).compactMap(\.lastAskedAt)
        return NudgePeriod(
            key: key,
            captureCount: captures.count,
            detailCount: episodes.reduce(0) { $0 + $1.details.count },
            lastVisitedAt: dates.max(),
            startAge: nil,
            sortOrder: sortOrder
        )
    }
}

/// The line a returning recording leads with.
enum ReturnQuote {
    /// The longest line that still reads at a glance, else the first line. Always one whole
    /// transcript segment, word for word.
    static func line(from segments: [TranscriptSegment]) -> String? {
        let lines = segments
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return lines.filter { $0.count <= 140 }.max { $0.count < $1.count } ?? lines.first
    }
}

/// Where the memory of past offers is kept.
enum ReturnStore {
    static let key = "retold.return.memory"

    static func load(from defaults: UserDefaults) -> ReturnMemory {
        guard let data = defaults.data(forKey: key),
              let memory = try? JSONDecoder().decode(ReturnMemory.self, from: data)
        else { return ReturnMemory() }
        return memory
    }

    static func save(_ memory: ReturnMemory, to defaults: UserDefaults) {
        guard let data = try? JSONEncoder().encode(memory) else { return }
        defaults.set(data, forKey: key)
    }
}
