import XCTest
@testable import ParraOS

final class DiskTests: XCTestCase {

    func testDiskFormat() {
        XCTAssertEqual(Formatters.disk(free: 156_350_794_815, total: 494_384_795_648), "156 GB libres de 494 GB")
        XCTAssertEqual(Formatters.disk(free: 0, total: 0), "—")
    }

    func testReadsDiskSpaceInBackground() {
        let reader = DiskReader()
        // La primera vez todavía no hay dato: solo se pide la lectura.
        XCTAssertEqual(reader.readSpace().total, 0)

        let hasSpace = expectation(for: NSPredicate { _, _ in reader.readSpace().total > 0 }, evaluatedWith: nil)
        wait(for: [hasSpace], timeout: 5)

        let space = reader.readSpace()
        XCTAssertGreaterThan(space.free, 0)
        XCTAssertLessThan(space.free, space.total)
    }
}
