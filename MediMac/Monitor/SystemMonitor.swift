import Foundation
import Observation

/// Coordina los cuatro lectores y actualiza `stats` una vez por segundo.
/// Es el único sitio de la app con temporizador; las vistas solo observan `stats`.
@Observable
final class SystemMonitor {
    private(set) var stats = SystemStats()

    private let cpuReader = CPUReader()
    private let memoryReader = MemoryReader()
    private let gpuReader = GPUReader()
    private let diskReader = DiskReader()

    init() {
        update()

        // Se añade en modo .common para que siga actualizando aunque haya un menú abierto.
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            self?.update()
        }
        RunLoop.main.add(timer, forMode: .common)
    }

    private func update() {
        var newStats = SystemStats()
        newStats.cpuUsage = cpuReader.readUsage()
        newStats.memoryUsed = memoryReader.readUsedMemory()
        newStats.memoryTotal = memoryReader.totalMemory
        newStats.gpuUsage = gpuReader.readUsage()
        newStats.diskFree = diskReader.readFreeSpace()

        let diskSpeed = diskReader.readSpeed()
        newStats.diskReadSpeed = diskSpeed.read
        newStats.diskWriteSpeed = diskSpeed.write

        stats = newStats
    }
}
