import Foundation

/// Lee el espacio total y libre del disco principal.
final class DiskReader {
    private var space: (free: Int64, total: Int64) = (0, 0)
    private var lastReadDate = Date.distantPast

    /// Devuelve el último espacio leído, en bytes. El libre incluye lo que macOS puede borrar si hace falta, como en el Finder.
    /// Calcularlo tarda unos 40 ms y casi no cambia: se lee en segundo plano y como mucho cada 30 segundos.
    /// Hasta que llega la primera lectura devuelve 0.
    func readSpace() -> (free: Int64, total: Int64) {
        if Date().timeIntervalSince(lastReadDate) >= 30 {
            lastReadDate = Date()
            DispatchQueue.global(qos: .utility).async { [weak self] in
                let keys: Set<URLResourceKey> = [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]
                let values = try? URL(fileURLWithPath: "/").resourceValues(forKeys: keys)
                let free = values?.volumeAvailableCapacityForImportantUsage ?? 0
                let total = Int64(values?.volumeTotalCapacity ?? 0)

                DispatchQueue.main.async {
                    self?.space = (free, total)
                }
            }
        }
        return space
    }
}
