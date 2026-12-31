import XCTest
@testable import ParraOS

final class CPUUsageTests: XCTestCase {

    func testHalfBusyIsFiftyPercent() {
        let previous = CPUTicks(busy: 100, total: 400)
        let current = CPUTicks(busy: 150, total: 500)

        XCTAssertEqual(CPUReader.cpuUsage(previous: previous, current: current), 50, accuracy: 0.001)
    }

    func testAllBusyIsHundredPercent() {
        let previous = CPUTicks(busy: 100, total: 400)
        let current = CPUTicks(busy: 200, total: 500)

        XCTAssertEqual(CPUReader.cpuUsage(previous: previous, current: current), 100, accuracy: 0.001)
    }

    func testAllIdleIsZeroPercent() {
        let previous = CPUTicks(busy: 100, total: 400)
        let current = CPUTicks(busy: 100, total: 500)

        XCTAssertEqual(CPUReader.cpuUsage(previous: previous, current: current), 0, accuracy: 0.001)
    }

    func testNoTicksElapsedIsZero() {
        let ticks = CPUTicks(busy: 100, total: 400)

        XCTAssertEqual(CPUReader.cpuUsage(previous: ticks, current: ticks), 0)
    }

    func testSumAddsAllCores() {
        let sum = CPUReader.sum([CPUTicks(busy: 10, total: 100), CPUTicks(busy: 30, total: 100)])

        XCTAssertEqual(sum.busy, 40)
        XCTAssertEqual(sum.total, 200)
    }

    func testReadsOneUsagePerCore() {
        let reader = CPUReader()
        let first = reader.readUsage()
        XCTAssertEqual(first.total, 0)
        XCTAssertTrue(first.cores.isEmpty)

        XCTAssertEqual(reader.readUsage().cores.count, ProcessInfo.processInfo.processorCount)
    }

    func testCounterResetIsZero() {
        let previous = CPUTicks(busy: 500, total: 1000)
        let current = CPUTicks(busy: 10, total: 20)

        XCTAssertEqual(CPUReader.cpuUsage(previous: previous, current: current), 0)
    }
}
