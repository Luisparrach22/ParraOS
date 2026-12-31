import IOKit.pwr_mgt
import XCTest
@testable import ParraOS

final class SleepBlockerTests: XCTestCase {

    func testBlocksAndReleasesSleep() {
        let blocker = SleepBlocker()

        blocker.change(to: true)
        XCTAssertTrue(blocker.isActive)
        XCTAssertEqual(activeAssertions(), 1)

        // Repetirlo no debe crear un segundo bloqueo, que se quedaría sin quitar.
        blocker.change(to: true)
        XCTAssertEqual(activeAssertions(), 1)

        blocker.change(to: false)
        XCTAssertFalse(blocker.isActive)
        XCTAssertEqual(activeAssertions(), 0)
    }

    /// Bloqueos que macOS tiene apuntados a nombre de ParraOS.
    private func activeAssertions() -> Int {
        var info: Unmanaged<CFDictionary>?
        IOPMCopyAssertionsByProcess(&info)
        let assertions = info?.takeRetainedValue() as? [NSNumber: [[String: Any]]]
        let own = assertions?[NSNumber(value: ProcessInfo.processInfo.processIdentifier)] ?? []
        return own.filter { $0["AssertName"] as? String == "ParraOS mantiene el Mac despierto" }.count
    }
}
