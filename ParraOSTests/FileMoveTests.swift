import XCTest
@testable import ParraOS

final class FileMoveTests: XCTestCase {
    private let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    private var source: URL { folder.appending(path: "foto.jpg") }
    private var destination: URL { folder.appending(path: "destino/foto.jpg") }

    override func setUpWithError() throws {
        try FileManager.default.createDirectory(at: folder.appending(path: "destino"), withIntermediateDirectories: true)
        try Data("nueva".utf8).write(to: source)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: folder)
    }

    func testMoves() throws {
        try FileMove(source: source, destination: destination).run()

        XCTAssertFalse(FileManager.default.fileExists(atPath: source.path))
        XCTAssertEqual(try String(contentsOf: destination, encoding: .utf8), "nueva")
    }

    func testNeverOverwritesWithoutAsking() throws {
        try Data("vieja".utf8).write(to: destination)

        XCTAssertThrowsError(try FileMove(source: source, destination: destination).run())
        XCTAssertEqual(try String(contentsOf: destination, encoding: .utf8), "vieja")
        XCTAssertTrue(FileManager.default.fileExists(atPath: source.path))
    }

    func testReplaceKeepsTheOldOneIfItFails() throws {
        try Data("vieja".utf8).write(to: destination)
        let missing = folder.appending(path: "noexiste.jpg")

        XCTAssertThrowsError(try FileMove(source: missing, destination: destination, replaces: true).run())
        XCTAssertEqual(try String(contentsOf: destination, encoding: .utf8), "vieja")
    }

    func testFreeName() throws {
        XCTAssertEqual(FileMove.freeName(for: destination), destination)
        try Data().write(to: destination)
        XCTAssertEqual(FileMove.freeName(for: destination).lastPathComponent, "foto 2.jpg")
        try Data().write(to: folder.appending(path: "destino/foto 2.jpg"))
        XCTAssertEqual(FileMove.freeName(for: destination).lastPathComponent, "foto 3.jpg")
    }

    @MainActor
    func testOneErrorDoesNotStopTheRest() async {
        let mover = FinderMover()
        let missing = folder.appending(path: "noexiste.jpg")
        await mover.run([
            FileMove(source: missing, destination: folder.appending(path: "destino/noexiste.jpg")),
            FileMove(source: source, destination: destination)
        ])

        XCTAssertEqual(mover.done, 1)
        XCTAssertEqual(mover.errors.count, 1)
        XCTAssertFalse(mover.isMoving)
        mover.close()
    }
}
