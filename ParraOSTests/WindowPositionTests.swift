import XCTest
@testable import ParraOS

final class WindowPositionTests: XCTestCase {
    // Un monitor a la derecha del principal, con el Dock ocupando 100 puntos abajo.
    private let area = CGRect(x: 1000, y: 100, width: 1600, height: 900)
    private let window = CGRect(x: 1100, y: 200, width: 800, height: 600)

    private func frame(_ position: WindowPosition) -> CGRect {
        position.frame(for: window, in: area)
    }

    func testHalves() {
        XCTAssertEqual(frame(.left), CGRect(x: 1000, y: 100, width: 800, height: 900))
        XCTAssertEqual(frame(.right), CGRect(x: 1800, y: 100, width: 800, height: 900))
        XCTAssertEqual(frame(.full), area)
    }

    func testCorners() {
        XCTAssertEqual(frame(.topLeft), CGRect(x: 1000, y: 550, width: 800, height: 450))
        XCTAssertEqual(frame(.topRight), CGRect(x: 1800, y: 550, width: 800, height: 450))
        XCTAssertEqual(frame(.bottomLeft), CGRect(x: 1000, y: 100, width: 800, height: 450))
        XCTAssertEqual(frame(.bottomRight), CGRect(x: 1800, y: 100, width: 800, height: 450))
    }

    func testCenterKeepsTheSize() {
        XCTAssertEqual(frame(.center), CGRect(x: 1400, y: 250, width: 800, height: 600))
    }

    func testWidescreen() {
        XCTAssertEqual(frame(.widescreen), CGRect(x: 1400, y: 325, width: 800, height: 450))

        // En una pantalla baja manda el alto, para que no se salga.
        let low = CGRect(x: 0, y: 0, width: 2000, height: 450)
        let wide = CGRect(x: 0, y: 0, width: 1900, height: 400)
        XCTAssertEqual(WindowPosition.widescreen.frame(for: wide, in: low).size, CGSize(width: 800, height: 450))
    }

    func testFlippedCountsFromTheTop() {
        let frame = CGRect(x: 10, y: 0, width: 100, height: 200)
        let flipped = WindowMover.flipped(frame, mainScreenHeight: 1000)

        XCTAssertEqual(flipped, CGRect(x: 10, y: 800, width: 100, height: 200))
        XCTAssertEqual(WindowMover.flipped(flipped, mainScreenHeight: 1000), frame)
    }
}
