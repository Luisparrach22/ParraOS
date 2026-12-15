import Foundation
import IOKit

/// Lee el uso de GPU desde IOKit (clase `IOAccelerator`).
/// Apple no documenta esta ruta: si algo falla devuelve nil y la vista muestra "N/D".
struct GPUReader {
    /// Devuelve el uso de GPU (0-100) del primer acelerador que tenga el dato, o nil.
    func readUsage() -> Double? {
        var iterator: io_iterator_t = 0
        let result = IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator)
        guard result == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(iterator) }

        // IOIteratorNext devuelve 0 cuando ya no quedan servicios.
        var service = IOIteratorNext(iterator)
        while service != 0 {
            let usage = readUtilization(from: service)
            IOObjectRelease(service)
            if let usage {
                return usage
            }
            service = IOIteratorNext(iterator)
        }
        return nil
    }

    /// Busca "Device Utilization %" dentro del diccionario "PerformanceStatistics" del servicio.
    private func readUtilization(from service: io_object_t) -> Double? {
        // La función "Create" devuelve el objeto retenido; takeRetainedValue hace que Swift lo libere.
        let property = IORegistryEntryCreateCFProperty(service, "PerformanceStatistics" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
        guard let statistics = property as? [String: Any] else { return nil }
        return (statistics["Device Utilization %"] as? NSNumber)?.doubleValue
    }
}
