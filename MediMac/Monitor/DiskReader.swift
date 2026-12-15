import Foundation
import IOKit

/// Lee el espacio libre del disco principal y la velocidad de lectura/escritura.
final class DiskReader {
    private var previousReadBytes: UInt64 = 0
    private var previousWriteBytes: UInt64 = 0
    private var previousTime: Date?

    private var freeSpace: Int64 = 0
    private var freeSpaceTime: Date?

    /// Espacio libre en "/" en bytes, incluyendo el espacio purgable (el mismo valor que el Finder).
    /// Calcularlo obliga a macOS a revisar el espacio purgable, que es lento, y casi no cambia:
    /// por eso solo se vuelve a leer cada 30 segundos. Si falla devuelve 0.
    func readFreeSpace() -> Int64 {
        if let freeSpaceTime, Date().timeIntervalSince(freeSpaceTime) < 30 {
            return freeSpace
        }

        let rootURL = URL(fileURLWithPath: "/")
        let values = try? rootURL.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        freeSpace = values?.volumeAvailableCapacityForImportantUsage ?? 0
        freeSpaceTime = Date()
        return freeSpace
    }

    /// Velocidad de lectura y escritura en bytes por segundo desde la lectura anterior.
    /// La primera vez devuelve 0 porque todavía no hay con qué comparar.
    func readSpeed() -> (read: Double, write: Double) {
        let bytes = readTotalBytes()
        let now = Date()

        var speed: (read: Double, write: Double) = (0, 0)
        if let previousTime {
            let seconds = now.timeIntervalSince(previousTime)
            speed.read = DiskReader.bytesPerSecond(previous: previousReadBytes, current: bytes.read, seconds: seconds)
            speed.write = DiskReader.bytesPerSecond(previous: previousWriteBytes, current: bytes.write, seconds: seconds)
        }

        previousReadBytes = bytes.read
        previousWriteBytes = bytes.write
        previousTime = now
        return speed
    }

    /// Fórmula pura: bytes transferidos entre dos lecturas divididos entre los segundos transcurridos.
    static func bytesPerSecond(previous: UInt64, current: UInt64, seconds: Double) -> Double {
        // Si el contador baja (por ejemplo, al expulsar un disco) o no ha pasado tiempo, no hay dato válido.
        guard current >= previous, seconds > 0 else { return 0 }
        return Double(current - previous) / seconds
    }

    /// Suma los bytes leídos y escritos de todos los discos (clase `IOBlockStorageDriver`).
    private func readTotalBytes() -> (read: UInt64, write: UInt64) {
        var total: (read: UInt64, write: UInt64) = (0, 0)
        var iterator: io_iterator_t = 0
        let result = IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOBlockStorageDriver"), &iterator)
        guard result == KERN_SUCCESS else { return total }
        defer { IOObjectRelease(iterator) }

        var service = IOIteratorNext(iterator)
        while service != 0 {
            let bytes = readBytes(from: service)
            total.read += bytes.read
            total.write += bytes.write
            IOObjectRelease(service)
            service = IOIteratorNext(iterator)
        }
        return total
    }

    /// Lee "Bytes (Read)" y "Bytes (Write)" del diccionario "Statistics" de un disco.
    private func readBytes(from service: io_object_t) -> (read: UInt64, write: UInt64) {
        let property = IORegistryEntryCreateCFProperty(service, "Statistics" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
        guard let statistics = property as? [String: Any] else { return (0, 0) }

        let read = (statistics["Bytes (Read)"] as? NSNumber)?.uint64Value ?? 0
        let write = (statistics["Bytes (Write)"] as? NSNumber)?.uint64Value ?? 0
        return (read, write)
    }
}
