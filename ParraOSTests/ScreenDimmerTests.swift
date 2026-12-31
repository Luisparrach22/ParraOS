import CoreGraphics
import XCTest
@testable import ParraOS

final class ScreenDimmerTests: XCTestCase {
    // Se prueba con la pantalla principal porque puede no haber un monitor externo conectado.
    private let screen = CGMainDisplayID()

    override func tearDown() {
        CGDisplayRestoreColorSyncSettings()
    }

    func testDimsTheScreen() {
        ScreenDimmer.setBrightness(0.9, of: screen)
        XCTAssertEqual(maximumRed(), 0.9, accuracy: 0.01)
    }

    func testNeverGoesBelowTheMinimum() {
        ScreenDimmer.setBrightness(0, of: screen)
        XCTAssertEqual(maximumRed(), CGGammaValue(ScreenDimmer.minimumBrightness), accuracy: 0.01)
    }

    func testOnlyUsesExternalScreens() {
        for screen in ScreenDimmer().externalScreens {
            XCTAssertEqual(CGDisplayIsBuiltin(screen), 0)
        }
    }

    /// Valor más alto de rojo que da la pantalla ahora mismo, de 0 a 1.
    private func maximumRed() -> CGGammaValue {
        var red = [CGGammaValue](repeating: 0, count: 256)
        var green = red
        var blue = red
        var count: UInt32 = 0
        CGGetDisplayTransferByTable(screen, 256, &red, &green, &blue, &count)
        return red[Int(count) - 1]
    }
}
