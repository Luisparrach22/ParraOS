import Foundation

/// Convierte los valores de `SystemStats` en texto para las vistas.
enum Formatters {
    /// Porcentaje sin decimales, por ejemplo "37 %". Si no hay dato devuelve "N/D".
    static func percent(_ value: Double?) -> String {
        guard let value else { return "N/D" }
        return String(format: "%.0f %%", value)
    }

    /// Memoria en GB binarios (1 GB = 1024³ bytes), igual que el Monitor de Actividad.
    static func memory(_ bytes: UInt64) -> String {
        String(format: "%.1f GB", Double(bytes) / 1_073_741_824)
    }

    /// Espacio de disco en GB decimales (1 GB = 1000³ bytes), igual que el Finder.
    static func diskSpace(_ bytes: Int64) -> String {
        String(format: "%.1f GB", Double(bytes) / 1_000_000_000)
    }

    /// Velocidad de disco en MB/s decimales.
    static func speed(_ bytesPerSecond: Double) -> String {
        String(format: "%.1f MB/s", bytesPerSecond / 1_000_000)
    }
}
