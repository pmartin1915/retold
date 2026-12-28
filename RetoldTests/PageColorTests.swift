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
        // Compared as drawn: the names alone always differ.
        func drawn(_ name: String, _ style: UIUserInterfaceStyle) -> UIColor? {
            UIColor(named: name)?.resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        }
        XCTAssertNotEqual(drawn("Canvas", .light), drawn("CanvasWhite", .light))
        XCTAssertEqual(drawn("Canvas", .dark), drawn("CanvasWhite", .dark), "Dark mode is the same for both")
    }
}
