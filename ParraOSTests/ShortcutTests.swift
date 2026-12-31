import Carbon.HIToolbox
import XCTest
@testable import ParraOS

final class ShortcutTests: XCTestCase {
    // Los tests usan los mismos ajustes que la app: se guardan los atajos del usuario y se devuelven al acabar.
    private var saved: Any?
    // Una combinación rara, para no chocar con las que ya estén en uso.
    private let shortcut = Shortcut(keyCode: kVK_F13, modifiers: controlKey | optionKey | shiftKey | cmdKey, key: "F13")

    override func setUp() {
        saved = UserDefaults.standard.object(forKey: GlobalShortcuts.shortcutsKey)
        UserDefaults.standard.removeObject(forKey: GlobalShortcuts.shortcutsKey)
    }

    override func tearDown() {
        UserDefaults.standard.set(saved, forKey: GlobalShortcuts.shortcutsKey)
    }

    func testShortcutText() {
        XCTAssertEqual(shortcut.text, "⌃⌥⇧⌘F13")
    }

    func testStartsWithDefaultShortcuts() {
        XCTAssertEqual(GlobalShortcuts().shortcuts[.openPanel], ShortcutAction.openPanel.defaultShortcut)
    }

    func testChangesAreRemembered() {
        GlobalShortcuts().change(.dimMore, to: shortcut)
        XCTAssertEqual(GlobalShortcuts().shortcuts[.dimMore], shortcut)
    }

    func testRemovedDefaultDoesNotComeBack() {
        GlobalShortcuts().change(.openPanel, to: nil)
        XCTAssertNil(GlobalShortcuts().shortcuts[.openPanel])
    }

    func testRunsTheHandlerWhenMacOSWarns() {
        let shortcuts = GlobalShortcuts()
        shortcuts.change(.dimLess, to: shortcut)
        XCTAssertFalse(shortcuts.failedActions.contains(.dimLess))

        var launched = false
        shortcuts.handlers[.dimLess] = { launched = true }

        // El mismo aviso que manda macOS al pulsar el atajo.
        var id = EventHotKeyID(signature: 0, id: UInt32(ShortcutAction.allCases.firstIndex(of: .dimLess)!))
        var event: EventRef?
        CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed), 0, 0, &event)
        SetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), MemoryLayout<EventHotKeyID>.size, &id)
        SendEventToEventTarget(event, GetApplicationEventTarget())

        XCTAssertTrue(launched)
    }

    func testSameShortcutIsTakenFromTheOtherAction() {
        let shortcuts = GlobalShortcuts()
        shortcuts.change(.dimMore, to: shortcut)
        shortcuts.change(.dimLess, to: shortcut)

        XCTAssertNil(shortcuts.shortcuts[.dimMore])
        XCTAssertEqual(shortcuts.shortcuts[.dimLess], shortcut)
    }
}
