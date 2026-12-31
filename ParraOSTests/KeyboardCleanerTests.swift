import XCTest
@testable import ParraOS

final class KeyboardCleanerTests: XCTestCase {
    func testOnlyBlocksKeyboardEvents() throws {
        let key = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: true))
        XCTAssertTrue(KeyboardCleaner.isKeyboard(key))
        // El subtipo 8 es el de las teclas de volumen y brillo; el 7, el de los botones del ratón.
        XCTAssertTrue(KeyboardCleaner.isKeyboard(try systemEvent(subtype: 8)))
        XCTAssertFalse(KeyboardCleaner.isKeyboard(try systemEvent(subtype: 7)))
    }

    private func systemEvent(subtype: Int16) throws -> CGEvent {
        let event = NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, subtype: subtype, data1: 0, data2: 0)
        return try XCTUnwrap(event?.cgEvent)
    }
}
