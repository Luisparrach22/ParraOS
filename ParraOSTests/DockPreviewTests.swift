import XCTest
@testable import ParraOS

@MainActor
final class DockPreviewTests: XCTestCase {
    private let screen = CGRect(x: 0, y: 0, width: 1400, height: 900)
    private let size = CGSize(width: 400, height: 200)

    func testCenteredAboveIcon() {
        let icon = CGRect(x: 700, y: 10, width: 60, height: 60)
        let origin = DockPreviewController.panelOrigin(icon: icon, panelSize: size, screen: screen, isDockVertical: false)

        XCTAssertEqual(origin, CGPoint(x: 530, y: 78))
    }

    func testDoesNotLeaveTheScreen() {
        let icon = CGRect(x: 20, y: 10, width: 60, height: 60)
        let origin = DockPreviewController.panelOrigin(icon: icon, panelSize: size, screen: screen, isDockVertical: false)

        XCTAssertEqual(origin.x, 8)
    }

    func testVerticalDockOnTheRight() {
        let icon = CGRect(x: 1330, y: 400, width: 60, height: 60)
        let origin = DockPreviewController.panelOrigin(icon: icon, panelSize: size, screen: screen, isDockVertical: true)

        XCTAssertEqual(origin, CGPoint(x: 922, y: 330))
    }
}
