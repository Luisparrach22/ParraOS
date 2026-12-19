import XCTest
@testable import ParraOS

final class NetworkSpeedTests: XCTestCase {

    func testTenMegabytesInOneSecond() {
        let speed = NetworkReader.bytesPerSecond(previous: 0, current: 10_000_000, seconds: 1)

        XCTAssertEqual(speed, 10_000_000, accuracy: 0.001)
    }

    func testFiveMegabytesInHalfSecond() {
        let speed = NetworkReader.bytesPerSecond(previous: 1_000, current: 5_001_000, seconds: 0.5)

        XCTAssertEqual(speed, 10_000_000, accuracy: 0.001)
    }

    func testNoChangeIsZero() {
        XCTAssertEqual(NetworkReader.bytesPerSecond(previous: 5_000, current: 5_000, seconds: 1), 0)
    }

    func testCounterGoingDownIsZero() {
        XCTAssertEqual(NetworkReader.bytesPerSecond(previous: 5_000, current: 1_000, seconds: 1), 0)
    }

    func testZeroSecondsIsZero() {
        XCTAssertEqual(NetworkReader.bytesPerSecond(previous: 0, current: 5_000, seconds: 0), 0)
    }
}
