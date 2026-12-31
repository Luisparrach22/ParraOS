import XCTest
@testable import ParraOS

final class ClipboardTests: XCTestCase {

    func testNewTextGoesFirst() {
        XCTAssertEqual(ClipboardHistory.adding("b", to: ["a"], limit: 20), ["b", "a"])
    }

    func testRepeatedTextMovesToTop() {
        XCTAssertEqual(ClipboardHistory.adding("a", to: ["c", "b", "a"], limit: 20), ["a", "c", "b"])
    }

    func testBlankTextIsIgnored() {
        XCTAssertEqual(ClipboardHistory.adding(" \n", to: ["a"], limit: 20), ["a"])
    }

    func testOnlyKeepsTheLimit() {
        let texts = (1...20).map { "texto \($0)" }
        let result = ClipboardHistory.adding("nuevo", to: texts, limit: 20)

        XCTAssertEqual(result.count, 20)
        XCTAssertEqual(result.first, "nuevo")
        XCTAssertFalse(result.contains("texto 20"))
    }
}
