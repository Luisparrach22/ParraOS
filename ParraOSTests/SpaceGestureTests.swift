import XCTest
@testable import ParraOS

/// Comprueban los datos del gesto sin enviarlo: enviarlo cambiaría de escritorio de verdad.
final class SpaceGestureTests: XCTestCase {
    func testMacOSAcceptsTheEventOfEachPhase() {
        for phase in SpaceGesture.Phase.allCases {
            XCTAssertEqual(SpaceGesture.event(phase, sign: 1)?.type.rawValue, 30)
        }
    }

    func testOnlyTheLastPhaseHasSpeed() {
        XCTAssertEqual(SpaceGesture.trackpadData(.began, sign: 1, timestamp: 0).count, 68)
        XCTAssertEqual(SpaceGesture.trackpadData(.changed, sign: 1, timestamp: 0).count, 68)
        XCTAssertEqual(SpaceGesture.trackpadData(.ended, sign: 1, timestamp: 0).count, 96)
    }

    func testDirectionChangesTheData() {
        XCTAssertNotEqual(SpaceGesture.trackpadData(.ended, sign: 1, timestamp: 0), SpaceGesture.trackpadData(.ended, sign: -1, timestamp: 0))
    }
}
