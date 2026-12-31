import XCTest
@testable import ParraOS

@MainActor
final class WindowLayoutTests: XCTestCase {
    private let laptop = LayoutScreen(name: "Portátil", frame: CGRect(x: 0, y: 0, width: 1000, height: 800), area: CGRect(x: 0, y: 50, width: 1000, height: 700))
    private let monitor = LayoutScreen(name: "Monitor", frame: CGRect(x: 1000, y: 0, width: 2000, height: 1000), area: CGRect(x: 1000, y: 0, width: 2000, height: 1000))
    private var savedLayouts: Any?

    // Los tests usan los ajustes de la app: se guardan los del usuario y se dejan como estaban.
    override func setUp() async throws {
        savedLayouts = UserDefaults.standard.object(forKey: WindowManager.layoutsKey)
        UserDefaults.standard.removeObject(forKey: WindowManager.layoutsKey)
    }

    override func tearDown() async throws {
        UserDefaults.standard.set(savedLayouts, forKey: WindowManager.layoutsKey)
    }

    func testReturnsToTheSamePlace() {
        let frame = CGRect(x: 1200, y: 100, width: 700, height: 450)
        let window = LayoutWindow(app: "a", appName: "A", frame: frame, screen: monitor)
        XCTAssertEqual(window.frame(in: [laptop, monitor]), frame)
    }

    func testUsesTheMainScreenIfItsOwnIsMissing() {
        let half = LayoutWindow(app: "a", appName: "A", frame: CGRect(x: 1000, y: 0, width: 1000, height: 1000), screen: monitor)
        XCTAssertEqual(half.frame(in: [laptop]), CGRect(x: 0, y: 50, width: 500, height: 700))
    }

    func testGroupsTheWindowsOfEachApp() {
        let windows = ["Safari", "Notas", "Safari"].map { LayoutWindow(app: $0, appName: $0, frame: laptop.area, screen: laptop) }
        let layout = WindowLayout(name: "Trabajo", windows: windows)
        XCTAssertEqual(layout.appNames, "Safari, Notas")
        XCTAssertEqual(layout.windowsByApp["Safari"]?.count, 2)
    }

    func testIsSavedWithItsShortcut() {
        let shortcuts = GlobalShortcuts()
        let manager = WindowManager(shortcuts: shortcuts)
        // ⌃⌥⇧⌘F12, para no chocar con ninguno de verdad.
        let shortcut = Shortcut(keyCode: 111, modifiers: 0x1B00, key: "F12")
        let window = LayoutWindow(app: "a", appName: "A", frame: laptop.area, screen: laptop)
        manager.layouts = [WindowLayout(name: "Trabajo", windows: [window], shortcut: shortcut)]

        XCTAssertTrue(shortcuts.zoneShortcuts.contains(shortcut))
        XCTAssertEqual(WindowManager(shortcuts: GlobalShortcuts()).layouts, manager.layouts)
    }
}
