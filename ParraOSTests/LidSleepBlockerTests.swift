import XCTest
@testable import ParraOS

final class LidSleepBlockerTests: XCTestCase {
    private var saved: Any?
    // Lo que se le ha ido pidiendo a macOS.
    private var requests: [Bool] = []

    override func setUp() {
        saved = UserDefaults.standard.object(forKey: LidSleepBlocker.activeKey)
        UserDefaults.standard.removeObject(forKey: LidSleepBlocker.activeKey)
    }

    override func tearDown() {
        UserDefaults.standard.set(saved, forKey: LidSleepBlocker.activeKey)
    }

    private func makeBlocker(works: Bool = true) -> LidSleepBlocker {
        LidSleepBlocker { isBlocked in
            self.requests.append(isBlocked)
            return works
        }
    }

    func testStartsOffWithoutTouchingTheMac() {
        XCTAssertFalse(makeBlocker().isActive)
        XCTAssertTrue(requests.isEmpty)
    }

    func testRestoresWhenTurnedOff() {
        let blocker = makeBlocker()
        blocker.change(to: true)
        XCTAssertTrue(blocker.isActive)
        XCTAssertTrue(UserDefaults.standard.bool(forKey: LidSleepBlocker.activeKey))

        blocker.change(to: false)
        XCTAssertEqual(requests, [true, false])
        XCTAssertFalse(UserDefaults.standard.bool(forKey: LidSleepBlocker.activeKey))
    }

    func testRestoresWhenTheAppCloses() {
        let blocker = makeBlocker()
        blocker.change(to: true)
        NotificationCenter.default.post(name: NSApplication.willTerminateNotification, object: nil)
        XCTAssertEqual(requests, [true, false])
        XCTAssertFalse(blocker.isActive)
    }

    func testRestoresAtStartAfterACrash() {
        UserDefaults.standard.set(true, forKey: LidSleepBlocker.activeKey)
        XCTAssertFalse(makeBlocker().isActive)
        XCTAssertEqual(requests, [false])
        XCTAssertFalse(UserDefaults.standard.bool(forKey: LidSleepBlocker.activeKey))
    }

    func testStaysOffIfMacOSRefuses() {
        let blocker = makeBlocker(works: false)
        blocker.change(to: true)
        XCTAssertFalse(blocker.isActive)
    }
}
