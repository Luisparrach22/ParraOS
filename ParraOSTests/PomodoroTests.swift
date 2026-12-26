import XCTest
@testable import ParraOS

final class PomodoroTests: XCTestCase {

    func testNewPomodoroIsStoppedAt25Minutes() {
        let pomodoro = PomodoroTimer()

        XCTAssertFalse(pomodoro.isActive)
        XCTAssertEqual(pomodoro.remainingTime(at: Date()), 1500)
    }

    func testRemainingTimeGoesDown() {
        let pomodoro = PomodoroTimer()
        pomodoro.start()

        XCTAssertTrue(pomodoro.isRunning)
        XCTAssertEqual(pomodoro.remainingTime(at: Date().addingTimeInterval(60)), 1440, accuracy: 1)
    }

    func testPauseKeepsRemainingTime() {
        let pomodoro = PomodoroTimer()
        pomodoro.start()
        pomodoro.pause()

        XCTAssertFalse(pomodoro.isRunning)
        XCTAssertTrue(pomodoro.isActive)
        XCTAssertEqual(pomodoro.remainingTime(at: Date().addingTimeInterval(60)), 1500, accuracy: 1)
    }

    func testRestStartsAfterWorkAndThenStops() {
        let pomodoro = PomodoroTimer()
        pomodoro.start()

        pomodoro.finishPhase()
        XCTAssertEqual(pomodoro.phase, .rest)
        XCTAssertTrue(pomodoro.isRunning)

        pomodoro.finishPhase()
        XCTAssertEqual(pomodoro.phase, .work)
        XCTAssertFalse(pomodoro.isActive)
    }

    func testTimeFormat() {
        XCTAssertEqual(Formatters.time(1500), "25:00")
        XCTAssertEqual(Formatters.time(64.2), "1:05")
        XCTAssertEqual(Formatters.time(0), "0:00")
    }
}
