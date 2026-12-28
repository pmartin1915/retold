import XCTest
@testable import Retold

final class PageColorTests: XCTestCase {
    /// The key and raw values are what is saved on people's phones.
    func testSavedNamesAreStable() {
        XCTAssertEqual(PageColor.key, "retold.pageColor")
        XCTAssertEqual(PageColor.allCases.map(\.rawValue), ["cream", "white"])
    }

    func testBothPagesExistAndDiffer() {
        XCTAssertNotNil(UIColor(named: "Canvas"))
        XCTAssertNotNil(UIColor(named: "CanvasWhite"))
        XCTAssertNotEqual(PageColor.cream.canvas, PageColor.white.canvas)
    }
}
