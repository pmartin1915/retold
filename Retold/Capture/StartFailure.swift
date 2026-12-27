import Foundation

/// Why a recording could not start, in words a person can act on (IDEAS 2026-11-17: during a phone
/// call the alert told the user to close Retold and showed a raw OSStatus).
enum StartFailure {
    /// AVAudioSession codes that mean something else holds the microphone:
    /// '!pri' insufficientPriority (a phone call), '!int' cannotInterruptOthers,
    /// '!rec' cannotStartRecording.
    private static let busyCodes = ["561017449", "560557684", "561145187"]

    static func isMicrophoneBusy(_ detail: String) -> Bool {
        busyCodes.contains { detail.contains($0) }
    }

    /// The alert's message. The technical detail stays on the unknown failures only: it is the one
    /// diagnostic a user can send (no crash reporting exists).
    static func message(for detail: String) -> String {
        isMicrophoneBusy(detail) ? AppCopy.micBusy : AppCopy.startFailedMessage + detail
    }
}
