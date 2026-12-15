import Foundation

/// Lee la velocidad de bajada y subida de internet.
/// Suma los bytes de las interfaces de red reales (Wi-Fi y Ethernet, cuyo nombre empieza por "en").
/// Se dejan fuera la interna del Mac (lo0) y las de VPN (utun) para no contar dos veces el mismo tráfico.
final class NetworkReader {
    private var previousReceived: UInt64 = 0
    private var previousSent: UInt64 = 0
    private var previousTime: Date?

    /// Velocidad de bajada y subida en bytes por segundo desde la lectura anterior.
    /// La primera vez devuelve 0 porque todavía no hay con qué comparar.
    func readSpeed() -> (download: Double, upload: Double) {
        let bytes = readTotalBytes()
        let now = Date()

        var speed: (download: Double, upload: Double) = (0, 0)
        if let previousTime {
            let seconds = now.timeIntervalSince(previousTime)
            speed.download = NetworkReader.bytesPerSecond(previous: previousReceived, current: bytes.received, seconds: seconds)
            speed.upload = NetworkReader.bytesPerSecond(previous: previousSent, current: bytes.sent, seconds: seconds)
        }

        previousReceived = bytes.received
        previousSent = bytes.sent
        previousTime = now
        return speed
    }

    /// Fórmula pura: bytes transferidos entre dos lecturas divididos entre los segundos transcurridos.
    static func bytesPerSecond(previous: UInt64, current: UInt64, seconds: Double) -> Double {
        // Los contadores del sistema vuelven a 0 al llegar a 4 GB. Si el contador baja,
        // o no ha pasado tiempo, no hay dato válido y se devuelve 0 en vez de un valor disparatado.
        guard current >= previous, seconds > 0 else { return 0 }
        return Double(current - previous) / seconds
    }

    /// Suma los bytes recibidos y enviados de todas las interfaces "en".
    private func readTotalBytes() -> (received: UInt64, sent: UInt64) {
        var total: (received: UInt64, sent: UInt64) = (0, 0)
        var addresses: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&addresses) == 0 else { return total }
        // getifaddrs reserva la lista para nosotros: hay que liberarla al terminar.
        defer { freeifaddrs(addresses) }

        // La lista es enlazada: cada elemento apunta al siguiente con ifa_next.
        var pointer = addresses
        while let interface = pointer?.pointee {
            let name = String(cString: interface.ifa_name)
            // Las estadísticas de cada interfaz vienen en su entrada de tipo AF_LINK.
            if name.hasPrefix("en"), interface.ifa_addr?.pointee.sa_family == UInt8(AF_LINK),
               let data = interface.ifa_data?.assumingMemoryBound(to: if_data.self).pointee {
                total.received += UInt64(data.ifi_ibytes)
                total.sent += UInt64(data.ifi_obytes)
            }
            pointer = interface.ifa_next
        }
        return total
    }
}
