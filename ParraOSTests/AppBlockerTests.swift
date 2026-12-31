import XCTest
@testable import ParraOS

final class AppBlockerTests: XCTestCase {
    // Los tests usan los mismos ajustes que la app: se guarda la lista del usuario y se devuelve al acabar.
    private var savedApps: Any?

    override func setUp() {
        savedApps = UserDefaults.standard.object(forKey: AppBlocker.blockedAppsKey)
        UserDefaults.standard.removeObject(forKey: AppBlocker.blockedAppsKey)
    }

    override func tearDown() {
        UserDefaults.standard.set(savedApps, forKey: AppBlocker.blockedAppsKey)
    }

    func testOnlyBlocksAppsInTheList() {
        let blocker = AppBlocker()
        XCTAssertFalse(blocker.isBlocked("com.apple.Chess"))

        blocker.blockedApps = ["com.apple.Chess"]
        XCTAssertTrue(blocker.isBlocked("com.apple.Chess"))
        XCTAssertFalse(blocker.isBlocked("com.apple.Music"))
        XCTAssertFalse(blocker.isBlocked(nil))
    }

    func testListIsRemembered() {
        AppBlocker().blockedApps = ["com.apple.Chess"]

        XCTAssertEqual(AppBlocker().blockedApps, ["com.apple.Chess"])
    }
}
