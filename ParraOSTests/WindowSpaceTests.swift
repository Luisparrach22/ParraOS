import XCTest
@testable import ParraOS

final class WindowSpaceTests: XCTestCase {
    private let area = CGRect(x: 0, y: 0, width: 1000, height: 800)
    // Un poco más ancha que la mitad, como las apps con ancho mínimo.
    private let left = CGRect(x: 0, y: 0, width: 560, height: 800)

    private func free(_ x: CGFloat, _ y: CGFloat, _ windows: [CGRect]) -> CGRect? {
        WindowSpace.free(at: CGPoint(x: x, y: y), in: area, windows: windows)
    }

    func testFreeSpace() {
        XCTAssertEqual(free(500, 400, []), area)
        XCTAssertEqual(free(800, 400, [left]), CGRect(x: 560, y: 0, width: 440, height: 800))

        let corner = CGRect(x: 560, y: 500, width: 440, height: 300)
        XCTAssertEqual(free(800, 100, [left, corner]), CGRect(x: 560, y: 0, width: 440, height: 500))
        // Con hueco entre dos ventanas.
        let right = CGRect(x: 800, y: 0, width: 200, height: 800)
        XCTAssertEqual(free(700, 100, [left, right]), CGRect(x: 560, y: 0, width: 240, height: 800))
    }

    func testIgnoresWindowsBehindOthersOrUnderTheCursor() {
        let behindLeft = CGRect(x: 100, y: 100, width: 600, height: 300)
        XCTAssertEqual(free(800, 200, [left, behindLeft]), CGRect(x: 560, y: 0, width: 440, height: 800))
        let underCursor = CGRect(x: 600, y: 100, width: 300, height: 300)
        XCTAssertEqual(free(800, 200, [left, underCursor]), CGRect(x: 560, y: 0, width: 440, height: 800))
    }

    func testNoSpaceLeft() {
        XCTAssertNil(free(950, 400, [CGRect(x: 0, y: 0, width: 900, height: 800)]))
    }

    func testPlacedWindows() {
        let right = CGRect(x: 500, y: 0, width: 500, height: 800)
        let topLeft = CGRect(x: 0, y: 400, width: 500, height: 400)
        let loose = CGRect(x: 200, y: 200, width: 300, height: 300)

        XCTAssertEqual(WindowSpace.placed(in: area, windows: [loose, right, area, topLeft, right]), [topLeft, right])
    }

    func testRestOfTheScreen() {
        XCTAssertEqual(WindowSpace.rest(of: left, in: area), CGRect(x: 560, y: 0, width: 440, height: 800))
        XCTAssertEqual(WindowSpace.rest(of: CGRect(x: 500, y: 0, width: 500, height: 800), in: area), CGRect(x: 0, y: 0, width: 500, height: 800))
        // Un cuarto, la pantalla entera o el centro no dejan un lado libre.
        XCTAssertNil(WindowSpace.rest(of: CGRect(x: 0, y: 400, width: 500, height: 400), in: area))
        XCTAssertNil(WindowSpace.rest(of: area, in: area))
        XCTAssertNil(WindowSpace.rest(of: CGRect(x: 200, y: 0, width: 300, height: 800), in: area))
    }

    func testSideBySide() {
        XCTAssertTrue(WindowSpace.areSideBySide(left, CGRect(x: 562, y: 0, width: 438, height: 800)))
        XCTAssertFalse(WindowSpace.areSideBySide(CGRect(x: 562, y: 0, width: 438, height: 800), left))
        XCTAssertFalse(WindowSpace.areSideBySide(left, CGRect(x: 700, y: 0, width: 300, height: 800)))
        // Se tocan solo por la esquina.
        XCTAssertFalse(WindowSpace.areSideBySide(CGRect(x: 0, y: 0, width: 500, height: 400), CGRect(x: 500, y: 390, width: 500, height: 410)))
    }
}
