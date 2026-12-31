import Foundation

/// Proceso leído del sistema, con lo que gasta.
struct RunningProcess {
    let pid: pid_t
    /// Proceso que lo ha abierto, por ejemplo Safari para cada una de sus pestañas. En una app es ella misma.
    let parent: pid_t
    let name: String
    let path: String
    /// Es una pieza de macOS y no una app.
    let isSystem: Bool
    /// Porcentaje de todo el Mac, de 0 a 100, igual que el medidor de CPU.
    var cpu: Double = 0
    var memory: UInt64 = 0
    /// Bytes por segundo.
    var download: Double = 0
    var upload: Double = 0
}

/// Fila de la ventana de procesos: un proceso, o una app sumada con todos los que ha abierto.
struct ProcessRow: Identifiable {
    let id: String
    let pid: pid_t
    let name: String
    let path: String
    let cpu: Double
    let memory: UInt64
    let download: Double
    let upload: Double
    /// Es nil si no tiene procesos dentro.
    var children: [ProcessRow]?

    static let systemID = "system"

    init(process: RunningProcess) {
        id = "p\(process.pid)"
        pid = process.pid
        name = process.name
        path = process.path
        cpu = process.cpu
        memory = process.memory
        download = process.download
        upload = process.upload
    }

    /// Suma los procesos. En la fila salen el nombre y la ruta del principal.
    init(id: String, pid: pid_t, name: String, path: String, processes: [RunningProcess], children: [ProcessRow]?) {
        self.id = id
        self.pid = pid
        self.name = name
        self.path = path
        self.children = children
        cpu = processes.reduce(0) { $0 + $1.cpu }
        memory = processes.reduce(0) { $0 + $1.memory }
        download = processes.reduce(0) { $0 + $1.download }
        upload = processes.reduce(0) { $0 + $1.upload }
    }

    /// Junta cada proceso con el que lo ha abierto, y las piezas de macOS en una sola fila.
    static func group(_ processes: [RunningProcess]) -> [ProcessRow] {
        let byPID = Dictionary(uniqueKeysWithValues: processes.map { ($0.pid, $0) })
        // Si el padre no se puede leer, el proceso va por su cuenta.
        let groups = Dictionary(grouping: processes) { byPID[$0.parent] == nil ? $0.pid : $0.parent }

        var rows: [ProcessRow] = []
        var systemProcesses: [RunningProcess] = []
        for (pid, members) in groups {
            guard let parent = byPID[pid] else { continue }
            if parent.isSystem {
                systemProcesses += members
            } else {
                let children = members.count > 1 ? members.map(ProcessRow.init) : nil
                rows.append(ProcessRow(id: "g\(pid)", pid: pid, name: parent.name, path: parent.path, processes: members, children: children))
            }
        }

        if !systemProcesses.isEmpty {
            // Son cientos y casi todos están parados: solo se enseñan los que gastan algo, aunque se suman todos.
            let active = systemProcesses.filter { $0.cpu >= 0.1 || $0.memory >= 50_000_000 || $0.download + $0.upload >= 1_000 }
            rows.append(ProcessRow(id: systemID, pid: 0, name: "Sistema", path: "", processes: systemProcesses, children: active.map(ProcessRow.init)))
        }
        return rows
    }

    /// Busca por nombre. Si solo coincide algún proceso de dentro, la fila se queda con esos.
    static func filter(_ rows: [ProcessRow], query: String) -> [ProcessRow] {
        guard !query.isEmpty else { return rows }
        return rows.compactMap { row in
            if row.name.localizedStandardContains(query) {
                return row
            }
            let children = (row.children ?? []).filter { $0.name.localizedStandardContains(query) }
            guard !children.isEmpty else { return nil }
            var row = row
            row.children = children
            return row
        }
    }

    /// Ordena las filas y también los procesos de dentro de cada una.
    static func sort(_ rows: [ProcessRow], by order: [KeyPathComparator<ProcessRow>]) -> [ProcessRow] {
        rows.map { row in
            var row = row
            row.children = row.children?.sorted(using: order)
            return row
        }.sorted(using: order)
    }
}

/// Consumo en un momento dado, para la gráfica del historial.
struct UsageSample: Identifiable {
    let date: Date
    let cpu: Double
    let memory: UInt64

    var id: Date { date }
}
