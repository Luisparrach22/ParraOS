import XCTest
@testable import ParraOS

@MainActor
final class ProcessMonitorTests: XCTestCase {
    private func process(_ pid: pid_t, parent: pid_t, _ name: String, isSystem: Bool = false, cpu: Double = 0, memory: UInt64 = 0) -> RunningProcess {
        RunningProcess(pid: pid, parent: parent, name: name, path: "", isSystem: isSystem, cpu: cpu, memory: memory)
    }

    func testCPUUsageFromTwoReadings() {
        XCTAssertEqual(ProcessReader.cpuUsage(previous: 100, current: 150, elapsed: 200), 25)
        // El contador ha bajado o no ha pasado tiempo.
        XCTAssertEqual(ProcessReader.cpuUsage(previous: 150, current: 100, elapsed: 200), 0)
        XCTAssertEqual(ProcessReader.cpuUsage(previous: 100, current: 150, elapsed: 0), 0)
    }

    func testParsesNettop() {
        let bytes = ProcessNetworkReader.parse(",bytes_in,bytes_out,\nmDNSResponder.470,55,47,\ncom.apple.WebKi.63278,22,62,\n")
        XCTAssertEqual(bytes.count, 2)
        XCTAssertEqual(bytes[470]?.received, 55)
        XCTAssertEqual(bytes[63278]?.sent, 62)
    }

    func testAddsTheChildrenToTheirApp() {
        let rows = ProcessRow.group([
            process(1, parent: 1, "Navegador", cpu: 1, memory: 100), process(2, parent: 1, "Pestaña", cpu: 4, memory: 300),
            process(3, parent: 3, "Editor", cpu: 2), process(4, parent: 99, "Sin padre", cpu: 1)
        ])
        let browser = rows.first { $0.name == "Navegador" }
        XCTAssertEqual(rows.count, 3)
        XCTAssertEqual(browser?.cpu, 5)
        XCTAssertEqual(browser?.memory, 400)
        XCTAssertEqual(browser?.children?.count, 2)
        XCTAssertNil(rows.first { $0.name == "Editor" }?.children)
    }

    func testSystemAddsEverythingButOnlyShowsTheActive() {
        let rows = ProcessRow.group([
            process(1, parent: 1, "activo", isSystem: true, cpu: 3, memory: 10), process(2, parent: 2, "parado", isSystem: true, memory: 20)
        ])
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].memory, 30)
        XCTAssertEqual(rows[0].children?.map(\.name), ["activo"])
    }

    func testSearchAndSort() {
        let rows = ProcessRow.group([
            process(1, parent: 1, "Navegador", cpu: 1), process(2, parent: 1, "Pestaña", cpu: 4), process(3, parent: 3, "Editor", cpu: 9)
        ])
        XCTAssertEqual(ProcessRow.filter(rows, query: "edit").map(\.name), ["Editor"])
        let found = ProcessRow.filter(rows, query: "pestana")
        XCTAssertEqual(found.map(\.name), ["Navegador"])
        XCTAssertEqual(found[0].children?.map(\.name), ["Pestaña"])

        let sorted = ProcessRow.sort(rows, by: [KeyPathComparator(\.cpu, order: .reverse)])
        XCTAssertEqual(sorted.map(\.name), ["Editor", "Navegador"])
        XCTAssertEqual(sorted[1].children?.map(\.name), ["Pestaña", "Navegador"])
    }

    func testHistoryFollowsTheSelectionAndForgetsClosedProcesses() {
        let monitor = ProcessMonitor()
        for _ in 0..<(ProcessMonitor.maximumSamples + 5) {
            monitor.show([process(1, parent: 1, "Editor", cpu: 9)], totalCPU: 30, totalMemory: 0)
        }
        XCTAssertEqual(monitor.samples.count, ProcessMonitor.maximumSamples)
        XCTAssertEqual(monitor.samples.last?.cpu, 30)
        monitor.selectedID = "g1"
        XCTAssertEqual(monitor.samples.last?.cpu, 9)

        // Al cerrarse el elegido se vuelve al total.
        monitor.show([], totalCPU: 20, totalMemory: 0)
        XCTAssertNil(monitor.selected)
        XCTAssertEqual(monitor.samples.last?.cpu, 20)
    }

    func testReadsTheRealProcesses() async {
        let reader = ProcessReader()
        _ = await reader.read()
        try? await Task.sleep(for: .milliseconds(300))
        let reading = await reader.read()

        let own = reading.processes.first { $0.pid == getpid() }
        XCTAssertGreaterThan(own?.memory ?? 0, 1_000_000)
        XCTAssertTrue(own?.path.contains("ParraOS") ?? false)
        // Entre todos suman el total, como mucho con el pequeño desfase entre las dos lecturas.
        XCTAssertEqual(reading.processes.reduce(0) { $0 + $1.cpu }, reading.cpu, accuracy: 5)
    }
}
