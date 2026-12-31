import Carbon.HIToolbox
import XCTest
@testable import ParraOS

@MainActor
final class WindowSwitcherTests: XCTestCase {
    private func window(_ title: String, pid: pid_t = 1, tabs: [String]? = nil) -> SwitcherWindow {
        // El elemento de las pestañas no se usa: basta con que haya uno.
        let tabs = tabs?.map { WindowTab(title: $0, element: AXUIElementCreateSystemWide()) }
        return SwitcherWindow(pid: pid, appName: "App \(pid)", title: title, tabs: tabs)
    }

    /// Lo que se ve en cada fila.
    private func texts(_ switcher: WindowSwitcher) -> [String] {
        switcher.rows.map { $0.tab?.title ?? $0.window.title }
    }

    func testStartsOnThePreviousWindowAndGoesAround() {
        let switcher = WindowSwitcher()
        switcher.show([window("uno"), window("dos"), window("tres")])
        XCTAssertEqual(switcher.selected?.window.title, "dos")

        switcher.move(by: 2)
        XCTAssertEqual(switcher.selected?.window.title, "uno")
        switcher.move(by: -1)
        XCTAssertEqual(switcher.selected?.window.title, "tres")
    }

    func testWithOneWindowOrNone() {
        let switcher = WindowSwitcher()
        switcher.show([window("uno")])
        XCTAssertEqual(switcher.selected?.window.title, "uno")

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

    func testSearchFindsWindowsAndTabs() {
        let switcher = WindowSwitcher()
        switcher.show([window("Documento"), window("Navegador", pid: 2, tabs: ["Correo", "Programación"])])
        XCTAssertEqual(texts(switcher), ["Documento", "Navegador"])

        switcher.startSearching()
        switcher.query = "programacion"
        XCTAssertEqual(texts(switcher), ["Programación"])
        XCTAssertEqual(switcher.selected?.tab?.title, "Programación")
        // El nombre de la app también cuenta.
        switcher.query = "app 2"
        XCTAssertEqual(texts(switcher), ["Navegador"])
        switcher.query = "nada"
        XCTAssertNil(switcher.selected)
    }

    func testExpandsAndCollapsesTabs() async {
        let switcher = WindowSwitcher()
        switcher.show([window("Documento"), window("Navegador", tabs: ["Correo", "Mapa"])])

        await switcher.expandSelected()
        XCTAssertEqual(texts(switcher), ["Documento", "Navegador", "Correo", "Mapa"])
        switcher.move(by: 2)
        XCTAssertEqual(switcher.selected?.tab?.title, "Mapa")

        switcher.collapseSelected()
        XCTAssertEqual(texts(switcher), ["Documento", "Navegador"])
        XCTAssertEqual(switcher.selected?.window.title, "Navegador")
    }

    func testShortcutIsHeldUntilItsKeysAreReleased() {
        let shortcut = Shortcut(keyCode: kVK_Tab, modifiers: optionKey, key: "⇥")
        XCTAssertTrue(shortcut.isHeld([.option]))
        XCTAssertTrue(shortcut.isHeld([.option, .shift]))
        XCTAssertFalse(shortcut.isHeld([.shift]))
    }
}
