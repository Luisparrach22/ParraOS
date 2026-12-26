import Foundation

/// Convierte los valores de `SystemStats` y del pomodoro en texto para las vistas.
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

    /// Memoria usada y total juntas, por ejemplo "11.9 GB / 16.0 GB".
    static func memory(used: UInt64, total: UInt64) -> String {
        "\(memory(used)) / \(memory(total))"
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
