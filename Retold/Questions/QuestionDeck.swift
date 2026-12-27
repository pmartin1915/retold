import Foundation

/// One authored question pattern. `{slot}` marks where a verified span goes. The full audited
/// deck and its lint are R3; R2 fixes the assembly mechanism and the six patterns of PLAN section 6.2.
struct QuestionTemplate: Equatable, Sendable {
    let id: String
    let cue: CueKind
    let pattern: String

    static let slotMarker = "{slot}"
    var slotCount: Int { pattern.components(separatedBy: Self.slotMarker).count - 1 }

    /// Only this file builds templates: every template in a Release build is a deck entry
    /// (R4.5, Sol R2 finding 2).
    fileprivate init(id: String, cue: CueKind, pattern: String) {
        self.id = id
        self.cue = cue
        self.pattern = pattern
    }

    #if DEBUG
    /// Tests only (non-deck patterns, e.g. a two-slot template). Release builds have no such path.
    static func fixture(id: String, cue: CueKind, pattern: String) -> QuestionTemplate {
        QuestionTemplate(id: id, cue: cue, pattern: pattern)
    }
    #endif
}

enum FilingTemplates {
    static let when = QuestionTemplate(
        id: "when.open", cue: .event,
        pattern: "Roughly when was this \u{2014} a year, or how old you were?")
    static let whenWithCue = QuestionTemplate(
        id: "when.cue", cue: .event,
        pattern: "You said '{slot}' \u{2014} roughly what year would that be?")
    static let who = QuestionTemplate(
        id: "who.person", cue: .people,
        pattern: "Who was {slot} to you, back then?")
    static let sensoryPlace = QuestionTemplate(
        id: "sensory.place", cue: .sensory,
        pattern: "Anything about {slot} itself \u{2014} the light, the sounds, the weather? However small.")
    static let referent = QuestionTemplate(
        id: "referent.open", cue: .event,
        pattern: "You mentioned {slot}. Is there anything else about that?")
    static let broad = QuestionTemplate(
        id: "broad.open", cue: .event,
        pattern: "Anything else at all, however small?")

    /// The six filing follow-ups, in offer order; QuestionDeck.all starts with these.
    static let all: [QuestionTemplate] = [broad, when, whenWithCue, who, sensoryPlace, referent]
}

/// The seeded question deck (PLAN section 8): the six filing follow-ups first, then the
/// authored templates below, in this order. Every pattern must pass LeadingQuestionLint and
/// WellnessLint; a pattern that fails either lint is a spec conflict, not something to patch.
/// The theme ids follow Guided Autobiography's themes (PLAN section 8: themes usable, text not).
enum QuestionDeck {
    static let all: [QuestionTemplate] = FilingTemplates.all + [
        QuestionTemplate(
            id: "period.else", cue: .period,
            pattern: "What else comes to mind from that time?"),
        QuestionTemplate(
            id: "period.who", cue: .period,
            pattern: "Who do you think of when you think of that time?"),
        QuestionTemplate(
            id: "period.where", cue: .period,
            pattern: "Is there anywhere that comes to mind from that time?"),
        QuestionTemplate(
            id: "period.slot", cue: .period,
            pattern: "When you think of {slot}, what comes back first?"),
        QuestionTemplate(
            id: "event.else", cue: .event,
            pattern: "Is there anything else about that?"),
        QuestionTemplate(
            id: "event.shape", cue: .event,
            pattern: "How do you remember it \u{2014} one moment, a stretch of days, something else?"),
        QuestionTemplate(
            id: "event.anyone", cue: .event,
            pattern: "Is there anyone you think of with this?"),
        QuestionTemplate(
            id: "sensory.everything", cue: .sensory,
            pattern: "Anything about the place itself \u{2014} the light, the sounds, the weather, what you were wearing? However small."),
        QuestionTemplate(
            id: "sensory.mentioned", cue: .sensory,
            pattern: "You mentioned {slot} \u{2014} is there anything else you remember of it?"),
        QuestionTemplate(
            id: "people.describe", cue: .people,
            pattern: "How would you describe {slot}?"),
        QuestionTemplate(
            id: "people.talk", cue: .people,
            pattern: "Is there anything about how {slot} talked that stays with you?"),
        QuestionTemplate(
            id: "people.together", cue: .people,
            pattern: "Is there anything you remember doing with {slot}?"),
        QuestionTemplate(
            id: "sequence.connect", cue: .sequence,
            pattern: "Does this connect to anything else you've thought about since?"),
        QuestionTemplate(
            id: "sequence.otherTimes", cue: .sequence,
            pattern: "Has anything about this come back to you at other times?"),
        QuestionTemplate(
            id: "theme.turningPoint", cue: .period,
            pattern: "Is there anything you'd call a turning point?"),
        QuestionTemplate(
            id: "theme.family", cue: .period,
            pattern: "What comes to mind when you think of where your family comes from?"),
        QuestionTemplate(
            id: "theme.work", cue: .period,
            pattern: "What comes to mind when you think of work you've done?"),
        QuestionTemplate(
            id: "theme.body", cue: .period,
            pattern: "Is there anything about your health and your body, at any age, that comes to mind?"),
        QuestionTemplate(
            id: "theme.close", cue: .period,
            pattern: "Who comes to mind when you think of someone you've been close to?"),
        // 2026-12-27: PLAN section 8 asks for about ten questions a theme; a card with one went
        // quiet after a single answer. New entries go at the end, so no earlier id moves.
        QuestionTemplate(
            id: "period.day", cue: .period,
            pattern: "What do you remember of an ordinary day back then?"),
        QuestionTemplate(
            id: "period.time", cue: .period,
            pattern: "Is there anything you spent a lot of your time on back then?"),
        QuestionTemplate(
            id: "people.met", cue: .people,
            pattern: "How did you come to know {slot}?"),
        QuestionTemplate(
            id: "theme.turningPoint.decided", cue: .period,
            pattern: "Is there anything you decided that you've thought about since?"),
        QuestionTemplate(
            id: "theme.turningPoint.unplanned", cue: .period,
            pattern: "Has anything come along that you hadn't planned for?"),
        QuestionTemplate(
            id: "theme.family.saying", cue: .period,
            pattern: "Is there anything someone in your family used to say?"),
        QuestionTemplate(
            id: "theme.family.handedDown", cue: .period,
            pattern: "Is there anything that was handed down to you?"),
        QuestionTemplate(
            id: "theme.work.who", cue: .period,
            pattern: "Who do you think of when you think of work?"),
        QuestionTemplate(
            id: "theme.work.learned", cue: .period,
            pattern: "Is there anything you learned to do at work?"),
        QuestionTemplate(
            id: "theme.body.moving", cue: .period,
            pattern: "Is there anything you did that kept you moving \u{2014} a sport, a dance, something else?"),
        QuestionTemplate(
            id: "theme.body.care", cue: .period,
            pattern: "Is there anyone you think of as having taken care of you?"),
        QuestionTemplate(
            id: "theme.close.met", cue: .period,
            pattern: "What do you remember of meeting someone who matters to you?"),
        QuestionTemplate(
            id: "theme.close.together", cue: .period,
            pattern: "Is there anything you and someone close to you did together?"),
        // "Say more" only (ThreadQuestion): asks about words the user picked. The engine never offers it.
        QuestionTemplate(
            id: "thread.open", cue: .event,
            pattern: "You said \u{201C}{slot}\u{201D}. What else comes to mind?"),
    ]

    /// The template with `id`, or nil when no deck template carries it.
    static func template(id: String) -> QuestionTemplate? {
        all.first { $0.id == id }
    }
}
