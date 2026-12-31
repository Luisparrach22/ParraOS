import Foundation

/// Ticks de CPU acumulados desde que arrancó el Mac, de un núcleo o de todos sumados.
struct CPUTicks {
    var busy: UInt64
    var total: UInt64
}

/// Lee el uso de CPU con `host_processor_info`.
/// El sistema solo da ticks acumulados, así que el porcentaje sale de comparar dos lecturas.
final class CPUReader {
    // Un elemento por núcleo.
    private var previousTicks: [CPUTicks] = []

    /// Devuelve el uso de CPU (0-100) desde la lectura anterior: el total y el de cada núcleo.
    /// La primera vez el total es 0 y no hay núcleos, porque todavía no hay con qué comparar.
    func readUsage() -> (total: Double, cores: [Double]) {
        let currentTicks = readTicks()
        defer { previousTicks = currentTicks }

        let cores = zip(previousTicks, currentTicks).map { CPUReader.cpuUsage(previous: $0, current: $1) }
        let total = CPUReader.cpuUsage(previous: CPUReader.sum(previousTicks), current: CPUReader.sum(currentTicks))
        return (previousTicks.isEmpty ? 0 : total, cores)
    }

    static func sum(_ ticks: [CPUTicks]) -> CPUTicks {
        ticks.reduce(CPUTicks(busy: 0, total: 0)) { CPUTicks(busy: $0.busy + $1.busy, total: $0.total + $1.total) }
    }

    /// Fórmula pura: ticks ocupados / ticks totales entre dos lecturas, en porcentaje.
    static func cpuUsage(previous: CPUTicks, current: CPUTicks) -> Double {
        // Si no ha pasado ningún tick o el contador se ha reiniciado, no hay dato válido
        // (además, restar UInt64 con resultado negativo cerraría la app).
        guard current.total > previous.total, current.busy >= previous.busy else { return 0 }

        let busyDiff = Double(current.busy - previous.busy)
        let totalDiff = Double(current.total - previous.total)
        return busyDiff / totalDiff * 100
    }

    /// Lee los ticks de cada núcleo. Devuelve una lista vacía si la llamada al sistema falla.
    private func readTicks() -> [CPUTicks] {
        var cpuCount: natural_t = 0
        var cpuInfo: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0

        let result = host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &cpuCount, &cpuInfo, &infoCount)
        guard result == KERN_SUCCESS, let cpuInfo else { return [] }

        // El sistema reserva este array para nosotros: hay que devolver la memoria al terminar.
        defer {
            let size = vm_size_t(infoCount) * vm_size_t(MemoryLayout<integer_t>.stride)
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: cpuInfo), size)
        }

        // El array va por núcleos: cada uno ocupa CPU_STATE_MAX posiciones (user, system, idle, nice).
        // Los valores son contadores sin signo de 32 bits, por eso se usa bitPattern.
        return (0..<Int(cpuCount)).map { core in
            let base = core * Int(CPU_STATE_MAX)
            let user = UInt64(UInt32(bitPattern: cpuInfo[base + Int(CPU_STATE_USER)]))
            let system = UInt64(UInt32(bitPattern: cpuInfo[base + Int(CPU_STATE_SYSTEM)]))
            let nice = UInt64(UInt32(bitPattern: cpuInfo[base + Int(CPU_STATE_NICE)]))
            let idle = UInt64(UInt32(bitPattern: cpuInfo[base + Int(CPU_STATE_IDLE)]))

            let busy = user + system + nice
            return CPUTicks(busy: busy, total: busy + idle)
        }
    }
}
