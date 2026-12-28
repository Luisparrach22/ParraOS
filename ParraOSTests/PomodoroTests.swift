import XCTest
@testable import ParraOS

final class PomodoroTests: XCTestCase {
    // Los tests usan los mismos ajustes que la app: se guarda la duración del usuario y se devuelve al acabar.
    private var savedMinutes: Any?

    override func setUp() {
        savedMinutes = UserDefaults.standard.object(forKey: PomodoroTimer.workMinutesKey)
        UserDefaults.standard.removeObject(forKey: PomodoroTimer.workMinutesKey)
    }

    override func tearDown() {
        UserDefaults.standard.set(savedMinutes, forKey: PomodoroTimer.workMinutesKey)
    }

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

    func testChangeWorkMinutes() {
        let pomodoro = PomodoroTimer()
        pomodoro.changeWorkMinutes(by: 15)

        XCTAssertFalse(pomodoro.isActive)
        XCTAssertEqual(pomodoro.remainingTime(at: Date()), 2400)

        // Al reiniciar se mantiene la duración elegida.
        pomodoro.start()
        pomodoro.reset()
        XCTAssertEqual(pomodoro.remainingTime(at: Date()), 2400)
    }

    func testWorkMinutesAreRemembered() {
        PomodoroTimer().changeWorkMinutes(by: 15)

        // Un pomodoro nuevo es como volver a abrir la app.
        let pomodoro = PomodoroTimer()
        XCTAssertEqual(pomodoro.workMinutes, 40)
        XCTAssertEqual(pomodoro.remainingTime(at: Date()), 2400)
        XCTAssertFalse(pomodoro.isActive)
    }

    func testWorkMinutesLimits() {
        let pomodoro = PomodoroTimer()

        pomodoro.changeWorkMinutes(by: -100)
        XCTAssertEqual(pomodoro.workMinutes, 5)

        pomodoro.changeWorkMinutes(by: 500)
        XCTAssertEqual(pomodoro.workMinutes, 120)
    }

    func testTimeFormat() {
        XCTAssertEqual(Formatters.time(1500), "25:00")
        XCTAssertEqual(Formatters.time(64.2), "1:05")
        XCTAssertEqual(Formatters.time(0), "0:00")
    }
}
