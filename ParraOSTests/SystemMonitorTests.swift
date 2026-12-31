import XCTest
@testable import ParraOS

final class SystemMonitorTests: XCTestCase {
    // Los tests usan los mismos ajustes que la app: se guardan y se devuelven al acabar.
    private let keys = [SystemMonitor.metricsEnabledKey, SystemMonitor.refreshSecondsKey]
    private var saved: [String: Any] = [:]

    override func setUp() {
        for key in keys {
            saved[key] = UserDefaults.standard.object(forKey: key)
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    override func tearDown() {
        for key in keys {
            UserDefaults.standard.set(saved[key], forKey: key)
        }
    }

    func testOnlyReadsMetricsWhileAViewIsOpen() {
        let monitor = SystemMonitor()
        XCTAssertEqual(monitor.stats.memoryUsed, 0)

        monitor.viewOpened()
        XCTAssertGreaterThan(monitor.stats.memoryUsed, 0)
        XCTAssertLessThan(monitor.stats.memoryUsed, monitor.stats.memoryTotal)
    }

    func testDisabledMetricsAreNotRead() {
        let monitor = SystemMonitor()
        monitor.metricsEnabled = false

        monitor.viewOpened()
        XCTAssertEqual(monitor.stats.memoryUsed, 0)
    }

    func testSettingsAreRemembered() {
        let monitor = SystemMonitor()
        XCTAssertTrue(monitor.metricsEnabled)
        XCTAssertEqual(monitor.refreshSeconds, 1)
        monitor.metricsEnabled = false
        monitor.refreshSeconds = 5

        // Un monitor nuevo es como volver a abrir la app.
        let newMonitor = SystemMonitor()
        XCTAssertFalse(newMonitor.metricsEnabled)
        XCTAssertEqual(newMonitor.refreshSeconds, 5)
    }
}
