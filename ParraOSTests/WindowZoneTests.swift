import Carbon.HIToolbox
import XCTest
@testable import ParraOS

@MainActor
final class WindowZoneTests: XCTestCase {
    // Los tests usan los mismos ajustes que la app: se guardan los del usuario y se devuelven al acabar.
    private let keys = [GlobalShortcuts.shortcutsKey, WindowManager.zonesKey]
    private var saved: [String: Any] = [:]
    private let screen = CGRect(x: 0, y: 0, width: 1200, height: 900)
    private let shortcut = Shortcut(keyCode: kVK_F13, modifiers: controlKey | optionKey | shiftKey | cmdKey, key: "F13")

    override func setUp() async throws {
        for key in keys {
            saved[key] = UserDefaults.standard.object(forKey: key)
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    override func tearDown() async throws {
        for key in keys {
            UserDefaults.standard.set(saved[key], forKey: key)
        }
    }

    private func zone(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> WindowZone {
        WindowZone(name: "Zona", x: x, y: y, width: width, height: height)
    }

    // MARK: - Medidas

    func testReadsTheThreeFormats() throws {
        XCTAssertEqual(WindowZone.value(from: "0.4"), 0.4)
        XCTAssertEqual(WindowZone.value(from: "0,4"), 0.4)
        XCTAssertEqual(WindowZone.value(from: "25%"), 0.25)
        XCTAssertEqual(WindowZone.value(from: " 25 % "), 0.25)
        XCTAssertEqual(try XCTUnwrap(WindowZone.value(from: "1/3")), 1.0 / 3, accuracy: 0.0001)
        XCTAssertEqual(WindowZone.value(from: "0"), 0)
        XCTAssertEqual(WindowZone.value(from: "1"), 1)
    }

    func testRejectsWrongValues() {
        for text in ["", "a", "1/0", "1/", "/3", "1/2/3", "120%", "-0.1", "2", "3/2", "%", "nan", "inf"] {
            XCTAssertNil(WindowZone.value(from: text), text)
        }
    }

    func testTextCanBeReadAgain() throws {
        for value in [0, 0.125, 0.4, 1.0 / 3, 2.0 / 3, 1] {
            XCTAssertEqual(try XCTUnwrap(WindowZone.value(from: WindowZone.text(from: value))), value, accuracy: 0.0001)
        }
    }

    func testValidZones() {
        XCTAssertTrue(WindowZone.templates.allSatisfy(\.isValid))
        XCTAssertFalse(zone(0.6, 0, 0.5, 1).isValid)
        XCTAssertFalse(zone(0, 0, 0, 1).isValid)
    }

    func testFrameCountsFromTheTop() {
        XCTAssertEqual(zone(0.5, 0, 0.5, 1.0 / 3).frame(in: screen), CGRect(x: 600, y: 600, width: 600, height: 300))
    }

    func testScreens() {
        XCTAssertTrue(ZoneScreens.ultrawide.includes(CGSize(width: 3440, height: 1440)))
        XCTAssertFalse(ZoneScreens.ultrawide.includes(CGSize(width: 1470, height: 956)))
        XCTAssertTrue(ZoneScreens.vertical.includes(CGSize(width: 1080, height: 1920)))
        XCTAssertTrue(ZoneScreens.normal.includes(CGSize(width: 1470, height: 956)))
    }

    // MARK: - Arrastre y atajos

    func testDraggingUsesTheZonesOfThatEdge() {
        let manager = WindowManager(shortcuts: GlobalShortcuts())
        func frame(_ x: CGFloat, _ y: CGFloat) -> CGRect? {
            manager.dragFrame(at: CGPoint(x: x, y: y), screen: screen, area: screen)
        }
        XCTAssertEqual(frame(0, 450), CGRect(x: 0, y: 0, width: 600, height: 900))

        // Tres columnas: al arrastrar arriba sale la que está bajo el cursor.
        manager.zones = Array(WindowZone.templates.prefix(3))
        XCTAssertEqual(frame(0, 450), CGRect(x: 0, y: 0, width: 400, height: 900))
        XCTAssertEqual(frame(600, 900), CGRect(x: 400, y: 0, width: 400, height: 900))
        // Las esquinas siguen siendo cuartos.
        XCTAssertEqual(frame(0, 890), CGRect(x: 0, y: 450, width: 600, height: 450))

        // Una zona para pantallas verticales no sale en esta.
        manager.zones = [zone(0, 0, 0.2, 1)]
        manager.zones[0].screens = .vertical
        XCTAssertEqual(frame(0, 450), CGRect(x: 0, y: 0, width: 600, height: 900))
    }

    func testZonesSharingAShortcut() {
        let shortcuts = GlobalShortcuts()
        shortcuts.change(.windowLeft, to: shortcut)
        let manager = WindowManager(shortcuts: shortcuts)
        manager.zones = Array(WindowZone.templates.prefix(2))
        manager.zones[0].shortcut = shortcut
        manager.zones[1].shortcut = shortcut

        // Primero la mitad izquierda, que tiene el mismo atajo, y después las dos zonas.
        let frames = manager.frames(for: shortcut, window: .zero, screen: screen.size, area: screen)
        XCTAssertEqual(frames.map(\.width), [600, 400, 400])
        // Se recuerdan al volver a abrir la app.
        XCTAssertEqual(WindowManager(shortcuts: GlobalShortcuts()).zones, manager.zones)
    }

    func testPressingAZoneShortcut() {
        let shortcuts = GlobalShortcuts()
        shortcuts.zoneShortcuts = [shortcut, shortcut]
        XCTAssertTrue(shortcuts.failedZoneShortcuts.isEmpty)

        var pressed: Shortcut?
        shortcuts.zoneHandler = { pressed = $0 }
        var id = EventHotKeyID(signature: 0, id: UInt32(ShortcutAction.allCases.count))
        var event: EventRef?
        CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed), 0, 0, &event)
        SetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), MemoryLayout<EventHotKeyID>.size, &id)
        SendEventToEventTarget(event, GetApplicationEventTarget())

        XCTAssertEqual(pressed, shortcut)
    }
}
