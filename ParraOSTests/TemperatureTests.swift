import XCTest
@testable import ParraOS

final class TemperatureTests: XCTestCase {

    func testAverageOfSeveralSensors() {
        let average = TemperatureReader.average([40, 42, 44])

        XCTAssertEqual(average ?? 0, 42, accuracy: 0.001)
    }

    func testAverageOfOneSensor() {
        XCTAssertEqual(TemperatureReader.average([37.5]) ?? 0, 37.5, accuracy: 0.001)
    }

    func testNoSensorsIsNil() {
        XCTAssertNil(TemperatureReader.average([]))
    }
}
