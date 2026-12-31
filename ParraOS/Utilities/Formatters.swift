import Foundation

/// Convierte los valores de `SystemStats` y del pomodoro en texto para las vistas.
enum Formatters {
    /// Porcentaje sin decimales, por ejemplo "37 %". Si no hay dato devuelve "N/D".
    static func percent(_ value: Double?) -> String {
        guard let value else { return "N/D" }
        return String(format: "%.0f %%", value)
    }

    /// Porcentaje con un decimal, para los procesos, que suelen gastar menos de un 1 %.
    static func decimalPercent(_ value: Double) -> String {
        String(format: "%.1f %%", value)
    }

    /// Memoria de un proceso: en MB por debajo de 1 GB. Si es 0 es que no se puede leer.
    static func shortMemory(_ bytes: UInt64) -> String {
        guard bytes > 0 else { return "—" }
        return bytes < 1_073_741_824 ? String(format: "%.0f MB", Double(bytes) / 1_048_576) : memory(bytes)
    }

    /// Memoria en GB binarios (1 GB = 1024³ bytes), igual que el Monitor de Actividad.
    static func memory(_ bytes: UInt64) -> String {
        String(format: "%.1f GB", Double(bytes) / 1_073_741_824)
    }

    /// Memoria usada y total juntas, por ejemplo "11.9 GB / 16.0 GB".
    static func memory(used: UInt64, total: UInt64) -> String {
        "\(memory(used)) / \(memory(total))"
    }

    /// Espacio libre y total del disco en GB decimales, igual que el Finder, por ejemplo "156 GB libres de 494 GB".
    static func disk(free: Int64, total: Int64) -> String {
        // Antes de la primera lectura todavía no hay dato.
        guard total > 0 else { return "—" }
        return String(format: "%.0f GB libres de %.0f GB", Double(free) / 1e9, Double(total) / 1e9)
    }

    /// Solo el espacio libre, para la barra de menú, por ejemplo "156 GB".
    static func freeDisk(_ free: Int64) -> String {
        guard free > 0 else { return "—" }
        return String(format: "%.0f GB", Double(free) / 1e9)
    }

    /// Tamaño de archivos, igual que el Finder, por ejemplo "1,2 GB".
    static func fileSize(_ bytes: Int64) -> String {
        bytes.formatted(.byteCount(style: .file))
    }

    /// Velocidad de red: en kB/s por debajo de 1 MB/s y en MB/s por encima, por ejemplo "350 kB/s".
    static func speed(_ bytesPerSecond: Double) -> String {
        if bytesPerSecond < 1_000_000 {
            return String(format: "%.0f kB/s", bytesPerSecond / 1_000)
        }
        return String(format: "%.1f MB/s", bytesPerSecond / 1_000_000)
    }

    /// Temperatura sin decimales, por ejemplo "42 °C". Si no hay dato devuelve "N/D".
    static func temperature(_ value: Double?) -> String {
        guard let value else { return "N/D" }
        return String(format: "%.0f °C", value)
    }

    /// Tiempo en minutos y segundos, por ejemplo "24:59".
    static func time(_ seconds: TimeInterval) -> String {
        // Se redondea hacia arriba para que llegue a "0:00" justo al terminar.
        let total = Int(seconds.rounded(.up))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
