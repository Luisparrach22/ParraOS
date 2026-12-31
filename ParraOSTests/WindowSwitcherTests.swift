import Carbon.HIToolbox
import XCTest
@testable import ParraOS

@MainActor
final class WindowSwitcherTests: XCTestCase {
    private func window(_ title: String, pid: pid_t = 1) -> SwitcherWindow {
        SwitcherWindow(pid: pid, appName: "App \(pid)", title: title)
    }

    func testStartsOnThePreviousWindowAndGoesAround() {
        let switcher = WindowSwitcher()
        switcher.show([window("uno"), window("dos"), window("tres")])
        XCTAssertEqual(switcher.selected?.title, "dos")

        switcher.move(by: 2)
        XCTAssertEqual(switcher.selected?.title, "uno")
        switcher.move(by: -1)
        XCTAssertEqual(switcher.selected?.title, "tres")
    }

    func testWithOneWindowOrNone() {
        let switcher = WindowSwitcher()
        switcher.show([window("uno")])
        XCTAssertEqual(switcher.selected?.title, "uno")

        switcher.show([])
        switcher.move(by: 1)
        XCTAssertNil(switcher.selected)
    }

    func testVisibleWindowsGoFirstAndTheRestByRecentApp() {
        let windows = [
            (window("minimizada antigua", pid: 1), Int.max),
            (window("detrás", pid: 1), 4),
            (window("otro escritorio", pid: 2), Int.max),
            (window("delante", pid: 3), 0)
        ].map { (window: $0.0, order: $0.1) }

        let sorted = WindowSwitcher.sorted(windows, recentApps: [3, 2, 1])
        XCTAssertEqual(sorted.map(\.title), ["delante", "detrás", "otro escritorio", "minimizada antigua"])
    }

    func testShortcutIsHeldUntilItsKeysAreReleased() {
        let shortcut = Shortcut(keyCode: kVK_Tab, modifiers: optionKey, key: "⇥")
        XCTAssertTrue(shortcut.isHeld([.option]))
        XCTAssertTrue(shortcut.isHeld([.option, .shift]))
        XCTAssertFalse(shortcut.isHeld([.shift]))
    }
}
