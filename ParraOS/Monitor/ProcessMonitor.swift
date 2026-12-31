import Foundation
import Observation

/// Datos de la ventana de procesos. Solo lee mientras la ventana se ve.
@MainActor
@Observable
final class ProcessMonitor {
    static let secondsBetweenReads = 3
    /// Lecturas que se guardan en el historial: 5 minutos.
    static let maximumSamples = 100
    /// Fila inventada para guardar el historial de todo el Mac con los demás.
    private static let totalID = "total"

    private(set) var rows: [ProcessRow] = []
    /// Historial de cada fila, por su id.
    private var history: [String: [UsageSample]] = [:]

    var query = ""
    var sortOrder = [KeyPathComparator(\ProcessRow.cpu, order: .reverse)]
    var selectedID: String?

    private let reader = ProcessReader()
    private let memoryReader = MemoryReader()
    @ObservationIgnored private var task: Task<Void, Never>?

    /// Filas que se ven, buscadas y ordenadas.
    var visibleRows: [ProcessRow] {
        ProcessRow.sort(ProcessRow.filter(rows, query: query), by: sortOrder)
    }

    /// La fila elegida, o nil si no hay ninguna o su proceso ya se ha cerrado.
    var selected: ProcessRow? {
        guard let selectedID else { return nil }
        return rows.first { $0.id == selectedID } ?? rows.lazy.flatMap { $0.children ?? [] }.first { $0.id == selectedID }
    }

    /// Historial de la fila elegida o, si no hay, el de todo el Mac.
    var samples: [UsageSample] {
        history[selected?.id ?? Self.totalID] ?? []
    }

    func start() {
        guard task == nil else { return }
        task = Task {
            // La primera lectura no tiene CPU: se repite pronto para enseñarla cuanto antes.
            if rows.isEmpty {
                rows = ProcessRow.group(await reader.read().processes)
                try? await Task.sleep(for: .seconds(1))
            }
            while !Task.isCancelled {
                let reading = await reader.read()
                show(reading.processes, totalCPU: reading.cpu, totalMemory: memoryReader.readUsedMemory())
                try? await Task.sleep(for: .seconds(Self.secondsBetweenReads))
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }

    func show(_ processes: [RunningProcess], totalCPU: Double, totalMemory: UInt64) {
        rows = ProcessRow.group(processes)

        let date = Date()
        // Se hace nuevo en cada lectura, así desaparece el de los procesos que se han cerrado.
        var newHistory: [String: [UsageSample]] = [:]
        func add(_ id: String, cpu: Double, memory: UInt64) {
            let previous = (history[id] ?? []).suffix(Self.maximumSamples - 1)
            newHistory[id] = previous + [UsageSample(date: date, cpu: cpu, memory: memory)]
        }
        add(Self.totalID, cpu: totalCPU, memory: totalMemory)
        for row in rows {
            add(row.id, cpu: row.cpu, memory: row.memory)
            for child in row.children ?? [] {
                add(child.id, cpu: child.cpu, memory: child.memory)
            }
        }
        history = newHistory
    }
}
