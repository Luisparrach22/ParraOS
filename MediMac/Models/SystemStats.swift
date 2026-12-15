import Foundation

/// Foto de las métricas del sistema en un momento dado.
/// La rellena `SystemMonitor` cada segundo y las vistas solo la leen.
struct SystemStats {
    /// Uso total de CPU, de 0 a 100.
    var cpuUsage: Double = 0

    /// Memoria en bytes.
    var memoryUsed: UInt64 = 0
    var memoryTotal: UInt64 = 0

    /// Uso de GPU de 0 a 100, o nil si no se ha podido leer (es una ruta no documentada).
    var gpuUsage: Double?

    /// Espacio libre del disco principal en bytes.
    var diskFree: Int64 = 0

    /// Velocidad del disco en bytes por segundo.
    var diskReadSpeed: Double = 0
    var diskWriteSpeed: Double = 0
}
