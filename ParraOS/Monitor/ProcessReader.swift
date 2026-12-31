import AppKit

// Función privada de macOS, la que usa el Monitor de Actividad para saber de qué app es cada proceso.
// El padre normal no sirve: el de las pestañas de Safari, por ejemplo, es launchd y no Safari.
@_silgen_name("responsibility_get_pid_responsible_for_pid")
private func responsibility_get_pid_responsible_for_pid(_ pid: pid_t) -> pid_t

/// Lee la CPU, la memoria y la red de cada proceso. macOS solo deja leer los del usuario: de los de
/// administrador se sabe la CPU que gastan entre todos, que es la que falta hasta el total.
/// Es un actor para que las lecturas no bloqueen la app y no se mezclen dos a la vez.
actor ProcessReader {
    /// Lo que se guarda de cada proceso entre dos lecturas: sus datos fijos y sus contadores.
    private struct KnownProcess {
        let startTime: UInt64
        let name: String
        let path: String
        let isSystem: Bool
        var cpuTime: UInt64 = 0
        var received: UInt64 = 0
        var sent: UInt64 = 0
    }

    private var knownProcesses: [pid_t: KnownProcess] = [:]
    private var previousTime: UInt64 = 0
    private var previousDate = Date.distantPast

    private let cpuReader = CPUReader()
    private let coreCount = Double(ProcessInfo.processInfo.activeProcessorCount)

    /// Devuelve el uso total de CPU y todos los procesos. La primera vez la CPU y la red son 0, porque se
    /// calculan comparando dos lecturas.
    func read() -> (cpu: Double, processes: [RunningProcess]) {
        let bytes = ProcessNetworkReader.readBytes()
        let totalCPU = cpuReader.readUsage().total
        let time = mach_absolute_time()
        let date = Date()
        let seconds = date.timeIntervalSince(previousDate)

        var processes: [RunningProcess] = []
        var newKnown: [pid_t: KnownProcess] = [:]
        for pid in readPIDs() {
            guard let usage = readUsage(of: pid) else { continue }
            // macOS reutiliza los pid: si ha empezado a otra hora, es otro proceso.
            let known = knownProcesses[pid].flatMap { $0.startTime == usage.ri_proc_start_abstime ? $0 : nil }
            var current = known ?? describe(pid, startTime: usage.ri_proc_start_abstime)
            current.cpuTime = usage.ri_user_time + usage.ri_system_time
            current.received = bytes[pid]?.received ?? 0
            current.sent = bytes[pid]?.sent ?? 0
            newKnown[pid] = current

            let parent = responsibility_get_pid_responsible_for_pid(pid)
            var process = RunningProcess(pid: pid, parent: parent, name: current.name, path: current.path, isSystem: current.isSystem)
            process.memory = usage.ri_phys_footprint
            if let known {
                process.cpu = Self.cpuUsage(previous: known.cpuTime, current: current.cpuTime, elapsed: time - previousTime) / coreCount
                process.download = NetworkReader.bytesPerSecond(previous: known.received, current: current.received, seconds: seconds)
                process.upload = NetworkReader.bytesPerSecond(previous: known.sent, current: current.sent, seconds: seconds)
            }
            processes.append(process)
        }
        knownProcesses = newKnown
        previousTime = time
        previousDate = date

        var others = RunningProcess(pid: 0, parent: 0, name: "Procesos de administrador", path: "", isSystem: true)
        others.cpu = max(0, totalCPU - processes.reduce(0) { $0 + $1.cpu })
        return (totalCPU, processes + [others])
    }

    /// Fórmula pura: tiempo de CPU gastado entre el tiempo transcurrido. Con 100 ocupa un núcleo entero.
    /// Los dos tiempos van en la misma unidad (ticks del reloj del Mac), así que no hay que convertirlos.
    static func cpuUsage(previous: UInt64, current: UInt64, elapsed: UInt64) -> Double {
        guard current >= previous, elapsed > 0 else { return 0 }
        return Double(current - previous) / Double(elapsed) * 100
    }

    private func readPIDs() -> [pid_t] {
        // Se deja sitio de sobra por si se abren procesos entre las dos llamadas.
        var pids = [pid_t](repeating: 0, count: Int(proc_listallpids(nil, 0)) + 100)
        let count = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        return Array(pids.prefix(Int(max(count, 0))))
    }

    /// Devuelve nil si el proceso es de otro usuario o ya se ha cerrado.
    private func readUsage(of pid: pid_t) -> rusage_info_v4? {
        var usage = rusage_info_v4()
        let result = withUnsafeMutablePointer(to: &usage) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) }
        }
        return result == 0 ? usage : nil
    }

    /// Nombre y ruta, que no cambian: solo se leen la primera vez que se ve el proceso.
    private func describe(_ pid: pid_t, startTime: UInt64) -> KnownProcess {
        var buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN))
        proc_pidpath(pid, &buffer, UInt32(buffer.count))
        let path = String(cString: buffer)

        let app = NSRunningApplication(processIdentifier: pid)
        let name = app?.localizedName ?? URL(fileURLWithPath: path).lastPathComponent
        let isSystemPath = ["/System/", "/usr/libexec/", "/usr/sbin/"].contains { path.hasPrefix($0) }
        // Safari o Notas también están en /System, pero son apps con icono en el Dock.
        return KnownProcess(startTime: startTime, name: name, path: path, isSystem: isSystemPath && app?.activationPolicy != .regular)
    }
}
