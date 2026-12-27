import XCTest
@testable import Retold

final class StartFailureTests: XCTestCase {
    /// The exact shape a device reported during a call on 2026-11-17: step name, then the NSError.
    func testPhoneCallSaysTheMicrophoneIsInUse() {
        let error = NSError(domain: NSOSStatusErrorDomain, code: 561_017_449)
        let message = StartFailure.message(for: "session activate: \(error)")
        XCTAssertEqual(message, AppCopy.micBusy)
        XCTAssertFalse(message.contains("561017449"))
    }

    func testUnknownFailureKeepsItsDetail() {
        let message = StartFailure.message(for: "audio file: fileCreateFailed")
        XCTAssertEqual(message, AppCopy.startFailedMessage + "audio file: fileCreateFailed")
    }
}
