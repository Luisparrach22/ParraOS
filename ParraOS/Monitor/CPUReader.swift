import Foundation

/// Ticks de CPU acumulados (sumando todos los núcleos) desde que arrancó el Mac.
struct CPUTicks {
    var busy: UInt64
    var total: UInt64
}

/// Lee el uso de CPU con `host_processor_info`.
/// El sistema solo da ticks acumulados, así que el porcentaje sale de comparar dos lecturas.
final class CPUReader {
    private var previousTicks: CPUTicks?

    /// Devuelve el uso total de CPU (0-100) desde la lectura anterior.
    /// La primera vez devuelve 0 porque todavía no hay con qué comparar.
    func readUsage() -> Double {
        guard let currentTicks = readTicks() else { return 0 }

        var usage = 0.0
        if let previousTicks {
            usage = CPUReader.cpuUsage(previous: previousTicks, current: currentTicks)
        }
        previousTicks = currentTicks
        return usage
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

    /// Suma los ticks de todos los núcleos. Devuelve nil si la llamada al sistema falla.
    private func readTicks() -> CPUTicks? {
        var cpuCount: natural_t = 0
        var cpuInfo: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0

        let result = host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &cpuCount, &cpuInfo, &infoCount)
        guard result == KERN_SUCCESS, let cpuInfo else { return nil }

        // El sistema reserva este array para nosotros: hay que devolver la memoria al terminar.
        defer {
            let size = vm_size_t(infoCount) * vm_size_t(MemoryLayout<integer_t>.stride)
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: cpuInfo), size)
        }

        var busy: UInt64 = 0
        var idle: UInt64 = 0
        // El array va por núcleos: cada uno ocupa CPU_STATE_MAX posiciones (user, system, idle, nice).
        // Los valores son contadores sin signo de 32 bits, por eso se usa bitPattern.
        for core in 0..<Int(cpuCount) {
            let base = core * Int(CPU_STATE_MAX)
            busy += UInt64(UInt32(bitPattern: cpuInfo[base + Int(CPU_STATE_USER)]))
            busy += UInt64(UInt32(bitPattern: cpuInfo[base + Int(CPU_STATE_SYSTEM)]))
            busy += UInt64(UInt32(bitPattern: cpuInfo[base + Int(CPU_STATE_NICE)]))
            idle += UInt64(UInt32(bitPattern: cpuInfo[base + Int(CPU_STATE_IDLE)]))
        }
        return CPUTicks(busy: busy, total: busy + idle)
    }
}
