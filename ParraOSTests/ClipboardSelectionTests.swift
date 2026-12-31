import XCTest
@testable import ParraOS

final class ClipboardSelectionTests: XCTestCase {
    private let clipboard = ClipboardHistory(pasteboard: NSPasteboard(name: .init("ParraOSTests")))
    private lazy var selection = ClipboardSelection(clipboard: clipboard)

    override func setUp() {
        // El último en copiarse es el primero de la lista: uno, dos, tres.
        for text in ["tres", "dos", "uno"] {
            clipboard.copy(ClipboardItem(kind: .text, text: text))
        }
    }

    func testMovesWithoutLeavingTheList() {
        XCTAssertEqual(selection.selectedItem?.text, "uno")
        selection.move(by: -1)
        XCTAssertEqual(selection.selectedItem?.text, "uno")

        selection.move(by: 10)
        XCTAssertEqual(selection.selectedItem?.text, "tres")
    }

    func testSearchSelectsTheFirstResult() {
        selection.move(by: 2)
        selection.query = "d"

        XCTAssertEqual(selection.results.map(\.text), ["dos"])
        XCTAssertEqual(selection.selectedItem?.text, "dos")

        selection.query = "nada"
        XCTAssertNil(selection.selectedItem)
        selection.move(by: 1)
        XCTAssertNil(selection.selectedItem)
    }

    func testRemovingTheLastOneSelectsThePrevious() {
        selection.move(by: 2)
        selection.removeSelected()

        XCTAssertEqual(selection.selectedItem?.text, "dos")
    }
}
