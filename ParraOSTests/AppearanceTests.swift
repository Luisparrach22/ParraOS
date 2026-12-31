import XCTest
@testable import ParraOS

@MainActor
final class AppearanceTests: XCTestCase {
    private var saved: Any?

    override func setUp() {
        saved = UserDefaults.standard.object(forKey: AppAppearance.key)
    }

    override func tearDown() {
        UserDefaults.standard.set(saved, forKey: AppAppearance.key)
        AppAppearance.system.apply()
        AppAppearance.applySaved()
    }

    func testAppliesTheSavedAppearance() {
        UserDefaults.standard.set("dark", forKey: AppAppearance.key)
        AppAppearance.applySaved()
        XCTAssertEqual(NSApplication.shared.appearance?.name, .darkAqua)

        AppAppearance.system.apply()
        XCTAssertNil(NSApplication.shared.appearance)
    }
}
