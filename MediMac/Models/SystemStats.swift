import Foundation

/// Foto de las métricas del sistema en un momento dado.
/// La rellena `SystemMonitor` cada segundo y las vistas solo la leen.
struct SystemStats {
    /// Uso total de CPU, de 0 a 100.
    var cpuUsage: Double = 0

    /// Memoria en bytes.
    var memoryUsed: UInt64 = 0
    var memoryTotal: UInt64 = 0

    /// Porcentaje de RAM usada (0-100), para la barra de progreso.
    var memoryUsage: Double {
        // Antes de la primera lectura el total es 0 y no se puede dividir.
        guard memoryTotal > 0 else { return 0 }
        return Double(memoryUsed) / Double(memoryTotal) * 100
    }

    /// Uso de GPU de 0 a 100, o nil si no se ha podido leer (es una ruta no documentada).
    var gpuUsage: Double?

    /// Espacio libre del disco principal en bytes.
    var diskFree: Int64 = 0

    /// Velocidad del disco en bytes por segundo.
    var diskReadSpeed: Double = 0
    var diskWriteSpeed: Double = 0
}
