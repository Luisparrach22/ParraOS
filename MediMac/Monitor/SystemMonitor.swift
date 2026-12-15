import Foundation
import Observation

/// Coordina los lectores y actualiza `stats` y `nowPlaying` una vez por segundo.
/// Es el único sitio de la app con temporizador; las vistas solo observan sus datos.
@Observable
final class SystemMonitor {
    private(set) var stats = SystemStats()
    /// Canción que suena en Música, o nil si no suena nada.
    private(set) var nowPlaying: NowPlaying?

    private let cpuReader = CPUReader()
    private let memoryReader = MemoryReader()
    private let gpuReader = GPUReader()
    private let diskReader = DiskReader()
    private let musicReader = MusicReader()

    init() {
        update()

        // Se añade en modo .common para que siga actualizando aunque haya un menú abierto.
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            self?.update()
        }
        // Margen para que macOS agrupe este aviso con los de otros procesos y gaste menos batería.
        timer.tolerance = 0.2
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

        // Solo se asigna si ha cambiado, para que el notch recogido no se redibuje cada segundo.
        let music = musicReader.read()
        if music != nowPlaying {
            nowPlaying = music
        }
    }
}
