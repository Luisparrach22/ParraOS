import XCTest
@testable import MediMac

final class DiskSpeedTests: XCTestCase {

    func testTenMegabytesInOneSecond() {
        let speed = DiskReader.bytesPerSecond(previous: 0, current: 10_000_000, seconds: 1)

        XCTAssertEqual(speed, 10_000_000, accuracy: 0.001)
    }

    func testFiveMegabytesInHalfSecond() {
        let speed = DiskReader.bytesPerSecond(previous: 1_000, current: 5_001_000, seconds: 0.5)

        XCTAssertEqual(speed, 10_000_000, accuracy: 0.001)
    }

    func testNoChangeIsZero() {
        XCTAssertEqual(DiskReader.bytesPerSecond(previous: 5_000, current: 5_000, seconds: 1), 0)
    }

    func testCounterGoingDownIsZero() {
        XCTAssertEqual(DiskReader.bytesPerSecond(previous: 5_000, current: 1_000, seconds: 1), 0)
    }

    func testZeroSecondsIsZero() {
        XCTAssertEqual(DiskReader.bytesPerSecond(previous: 0, current: 5_000, seconds: 0), 0)
    }
}
