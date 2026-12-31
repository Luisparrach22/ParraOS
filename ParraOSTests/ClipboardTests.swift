import XCTest
@testable import ParraOS

final class ClipboardTests: XCTestCase {
    // Portapapeles propio de los tests, para no tocar el del usuario.
    private let pasteboard = NSPasteboard(name: .init("ParraOSTests"))
    private let png = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: 4, pixelsHigh: 2, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!.representation(using: .png, properties: [:])!

    // Los ajustes del usuario se guardan y se devuelven al acabar.
    private let keys = [ClipboardHistory.limitKey, ClipboardHistory.excludedAppsKey, ClipboardHistory.keepsItemsKey]
    private var saved: [String: Any] = [:]

    override func setUp() {
        for key in keys {
            saved[key] = UserDefaults.standard.object(forKey: key)
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    override func tearDown() {
        for key in keys {
            UserDefaults.standard.set(saved[key], forKey: key)
        }
    }

    private func text(_ text: String) -> ClipboardItem {
        ClipboardItem(kind: .text, text: text)
    }

    private func adding(_ new: String, to texts: [String], limit: Int = 20) -> [String] {
        ClipboardHistory.adding(text(new), to: texts.map(text), limit: limit).map(\.text)
    }

    // MARK: - Lista

    func testNewTextGoesFirst() {
        XCTAssertEqual(adding("b", to: ["a"]), ["b", "a"])
    }

    func testRepeatedTextMovesToTop() {
        XCTAssertEqual(adding("a", to: ["c", "b", "a"]), ["a", "c", "b"])
    }

    func testBlankTextIsIgnored() {
        XCTAssertEqual(adding(" \n", to: ["a"]), ["a"])
    }

    func testOnlyKeepsTheLimit() {
        let result = adding("nuevo", to: (1...20).map { "texto \($0)" })

        XCTAssertEqual(result.count, 20)
        XCTAssertEqual(result.first, "nuevo")
        XCTAssertFalse(result.contains("texto 20"))
    }

    func testOldImagesAreRemovedWhenTheyUseTooMuchMemory() {
        let bigImage = Data(count: ClipboardHistory.maximumImageBytes / 2)
        let images = (1...3).map { ClipboardItem(kind: .image, text: "Imagen \($0)", image: bigImage) }

        let result = ClipboardHistory.trimmed(images + [text("texto")], limit: 20)
        XCTAssertEqual(result.map(\.text), ["Imagen 1", "Imagen 2", "texto"])
    }

    // MARK: - Portapapeles

    func testKeepsFormatAndCanCopyPlainText() {
        let history = ClipboardHistory(pasteboard: pasteboard)
        pasteboard.clearContents()
        pasteboard.setString("hola", forType: .string)
        pasteboard.setData(Data("<b>hola</b>".utf8), forType: .html)
        history.update()

        history.copy(history.items[0])
        XCTAssertEqual(pasteboard.data(forType: .html), Data("<b>hola</b>".utf8))

        history.copy(history.items[0], asPlainText: true)
        XCTAssertNil(pasteboard.data(forType: .html))
        XCTAssertEqual(pasteboard.string(forType: .string), "hola")
        XCTAssertEqual(history.items.count, 1)
    }

    func testReadsImages() {
        let history = ClipboardHistory(pasteboard: pasteboard)
        pasteboard.clearContents()
        pasteboard.setData(png, forType: .png)
        history.update()

        let hasImage = expectation(for: NSPredicate { _, _ in !history.items.isEmpty }, evaluatedWith: nil)
        wait(for: [hasImage], timeout: 5)
        XCTAssertEqual(history.items[0].text, "Imagen de 4 × 2")
        XCTAssertEqual(history.items[0].image, png)
    }

    func testReadsFiles() {
        let history = ClipboardHistory(pasteboard: pasteboard)
        pasteboard.clearContents()
        pasteboard.writeObjects([NSURL(fileURLWithPath: "/etc/hosts"), NSURL(fileURLWithPath: "/etc/shells")])
        history.update()

        XCTAssertEqual(history.items.first?.kind, .files)
        XCTAssertEqual(history.items.first?.text, "hosts, shells")
        XCTAssertEqual(history.items.first?.filePaths, ["/etc/hosts", "/etc/shells"])
    }

    func testIgnoresPasswordsAndExcludedApps() {
        let history = ClipboardHistory(pasteboard: pasteboard)
        pasteboard.clearContents()
        pasteboard.setString("secreto", forType: .string)
        pasteboard.setString("", forType: .init("org.nspasteboard.ConcealedType"))
        history.update()
        XCTAssertTrue(history.items.isEmpty)

        history.excludedApps = [NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""]
        pasteboard.clearContents()
        pasteboard.setString("desde una app excluida", forType: .string)
        history.update()
        XCTAssertTrue(history.items.isEmpty)
    }

    // MARK: - Guardado

    func testKeepsItemsOnDiskOnlyWhenEnabled() {
        let store = ClipboardStore(folder: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
        defer { store.deleteAll() }

        let history = ClipboardHistory(pasteboard: pasteboard, store: store)
        history.copy(text("sin guardar"))
        history.saveNow()
        XCTAssertFalse(FileManager.default.fileExists(atPath: store.folder.path))

        history.keepsItems = true
        history.copy(ClipboardItem(kind: .image, text: "Imagen", image: png))
        history.copy(ClipboardItem(kind: .text, text: "hola", formats: ["public.html": Data("<b>hola</b>".utf8)]))
        history.saveNow()

        // Un historial nuevo es como volver a abrir la app.
        let items = ClipboardHistory(pasteboard: pasteboard, store: store).items
        XCTAssertEqual(items.map(\.text), ["hola", "Imagen", "sin guardar"])
        XCTAssertEqual(items[0].formats.count, 1)
        XCTAssertEqual(items[1].image, png)
    }

    func testClearingAlsoDeletesTheImagesOnDisk() throws {
        let store = ClipboardStore(folder: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
        defer { store.deleteAll() }

        try store.save([ClipboardItem(kind: .image, text: "Imagen", image: png)])
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: store.folder.path).count, 2)

        try store.save([])
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: store.folder.path), ["historial.json"])
        XCTAssertTrue(store.load().isEmpty)
    }

    // MARK: - Búsqueda

    func testSearchIgnoresCaseAndAccents() {
        let item = ClipboardItem(kind: .text, text: "Reunión del lunes", appName: "Notas", windowTitle: "Trabajo")

        XCTAssertTrue(item.matches("reunion"))
        XCTAssertTrue(item.matches("NOTAS"))
        XCTAssertTrue(item.matches("trabajo"))
        XCTAssertFalse(item.matches("martes"))
    }
}
