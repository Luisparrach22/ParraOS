import XCTest
@testable import ParraOS

/// Un fallo en estas rutas borraría archivos importantes.
final class CleanPathTests: XCTestCase {
    // Dentro de Library/Caches, porque la carpeta temporal está en /private y no se puede limpiar.
    private let folder = URL.cachesDirectory.appending(path: "ParraOSTests-\(UUID().uuidString)")

    override func setUpWithError() throws {
        try FileManager.default.createDirectory(at: folder.appending(path: "sub"), withIntermediateDirectories: true)
        for name in ["a.tmp", "b.tmp", "c.txt", ".oculto.tmp", "x[1].log", "com.apple.algo", "sub/d.tmp"] {
            try Data(count: 5_000).write(to: folder.appending(path: name))
        }
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: folder)
    }

    private func names(_ path: String) throws -> [String] {
        try CleanPath.items(in: path).map(\.lastPathComponent).sorted()
    }

    // MARK: - Rutas bloqueadas

    func testBlocksSystemFolders() {
        let paths = ["/", "//", "/*", "/System", "/System/Library/Caches/a", "/bin/a/b/c", "/sbin", "/usr/local/a/b", "/etc/a/b/c", "/var/log/a/b", "/private/tmp/a/b", "/tmp/a/b/c"]
        for path in paths {
            XCTAssertNotNil(CleanPath.problem(in: path), path)
        }
    }

    func testBlocksTricksToReachThem() {
        let paths = ["/system/Library/a/b", "/S*/Library/a/b", "//System/a/b/c", "/Users/../System/a/b", "~/Library/Caches/../..", "/./System/a/b", "~", "~root/a/b/c", "Library/Caches/a/b", "", "~/Library/**", "/opt/**/a"]
        for path in paths {
            XCTAssertNotNil(CleanPath.problem(in: path), path)
        }
    }

    func testNeedsFourLevelsInImportantFolders() {
        for path in ["~/", "~/*", "~/Documents", "~/Documents/", "~/Documents/*", "/Library/Caches/a", "/library/caches/a", "/Applications/a.app", "/Users", "/Volumes/USB/a"] {
            XCTAssertNotNil(CleanPath.problem(in: path), path)
        }
        for path in ["~/Library/Caches", "~/Library/Caches/*", "~/Downloads/*.tmp", "/Library/Caches/a/Logs", "/Volumes/USB/a/b", "/opt/cache"] {
            XCTAssertNil(CleanPath.problem(in: path), path)
        }
    }

    func testBuiltInTargetsAreValid() {
        for target in CleanTarget.builtIn {
            XCTAssertNil(CleanPath.problem(in: target.path))
        }
    }

    // MARK: - Búsqueda

    func testFolderGivesItsContentsWithoutHiddenOrAppleFiles() throws {
        let expected = ["a.tmp", "b.tmp", "c.txt", "sub", "x[1].log"]
        XCTAssertEqual(try names(folder.path), expected)
        XCTAssertEqual(try names(folder.path + "/*"), expected)
    }

    func testWildcards() throws {
        XCTAssertEqual(try names(folder.path + "/*.tmp"), ["a.tmp", "b.tmp"])
        XCTAssertEqual(try names(folder.path + "/*/d.tmp"), ["d.tmp"])
        // Solo el * es especial.
        XCTAssertEqual(try names(folder.path + "/?.tmp"), [])
        XCTAssertEqual(try names(folder.path + "/x[1]*"), ["x[1].log"])
        XCTAssertEqual(try names(folder.path + "/a.tmp"), ["a.tmp"])
        XCTAssertEqual(try names(folder.path + "/noexiste/a"), [])
    }

    func testBlockedPathsGiveNothing() throws {
        XCTAssertEqual(try names("/etc"), [])
        XCTAssertEqual(try names("~/Documents"), [])
    }

    func testLinksDoNotReachOtherFolders() throws {
        let toSystem = folder.appending(path: "sistema")
        let toHome = folder.appending(path: "inicio")
        try FileManager.default.createSymbolicLink(at: toSystem, withDestinationURL: URL(fileURLWithPath: "/usr"))
        try FileManager.default.createSymbolicLink(at: toHome, withDestinationURL: URL(fileURLWithPath: NSHomeDirectory()))

        // Un enlace al final se borra él, no lo que hay al otro lado.
        XCTAssertEqual(try names(toSystem.path), ["sistema"])
        XCTAssertEqual(try names(toSystem.path + "/bin"), [])
        XCTAssertEqual(try names(toHome.path + "/Documents"), [])
        XCTAssertEqual(try names(toHome.path + "/Doc*"), [])
    }

    // MARK: - Limpieza

    @MainActor
    func testCleansOnlyTheSelectedTargets() async {
        let saved = UserDefaults.standard.object(forKey: DiskCleaner.customTargetsKey)
        UserDefaults.standard.removeObject(forKey: DiskCleaner.customTargetsKey)
        defer { UserDefaults.standard.set(saved, forKey: DiskCleaner.customTargetsKey) }

        let cleaner = DiskCleaner(targets: [], trash: { try FileManager.default.removeItem(at: $0) })
        XCTAssertNotNil(cleaner.add(CleanTarget(name: "Mal", path: "/System", category: .other)))
        let temporary = CleanTarget(name: "Temporales", path: folder.path + "/*.tmp", category: .other)
        let texts = CleanTarget(name: "Textos", path: folder.path + "/*.txt", category: .other)
        XCTAssertNil(cleaner.add(temporary))
        XCTAssertNotNil(cleaner.add(temporary))
        XCTAssertNil(cleaner.add(texts))
        // Las rutas añadidas se recuerdan.
        XCTAssertEqual(DiskCleaner(targets: []).targets.map(\.name), ["Temporales", "Textos"])

        await cleaner.analyze()
        XCTAssertEqual(cleaner.results[temporary.id]?.size, 16_384)
        cleaner.selected = [temporary.id]
        await cleaner.clean()

        XCTAssertEqual(cleaner.results[temporary.id]?.items.count, 0)
        XCTAssertEqual(cleaner.results[texts.id]?.items.count, 1)
        XCTAssertTrue(cleaner.failedItems.isEmpty)
    }
}
