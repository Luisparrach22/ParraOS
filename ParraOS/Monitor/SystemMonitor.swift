import Foundation
import Observation

/// Coordina los lectores: revisa la música cada segundo y las métricas cada los segundos elegidos en Preferencias.
/// Es el único sitio de la app que se repite cada segundo; las vistas solo observan sus datos.
/// Por eso también revisa el portapapeles, en vez de tener otro temporizador para él.
/// Las métricas solo se leen mientras alguna vista las muestra (panel de la barra o notch desplegado),
/// para ahorrar batería. La música se lee siempre porque el notch recogido la necesita.
@Observable
final class SystemMonitor {
    static let metricsEnabledKey = "metricsEnabled"
    static let refreshSecondsKey = "refreshSeconds"

    private(set) var stats = SystemStats()
    /// Canción que suena en Música, o nil si no suena nada.
    private(set) var nowPlaying: NowPlaying?
    let clipboard = ClipboardHistory()

    /// Si está desactivado, las métricas ni se leen ni se muestran.
    var metricsEnabled = UserDefaults.standard.object(forKey: metricsEnabledKey) as? Bool ?? true {
        didSet { UserDefaults.standard.set(metricsEnabled, forKey: Self.metricsEnabledKey) }
    }
    /// Segundos entre dos lecturas de las métricas.
    var refreshSeconds = UserDefaults.standard.object(forKey: refreshSecondsKey) as? Int ?? 1 {
        didSet { UserDefaults.standard.set(refreshSeconds, forKey: Self.refreshSecondsKey) }
    }

    private let cpuReader = CPUReader()
    private let memoryReader = MemoryReader()
    private let gpuReader = GPUReader()
    private let diskReader = DiskReader()
    private let networkReader = NetworkReader()
    private let temperatureReader = TemperatureReader()
    private let musicReader = MusicReader()

    // Número de vistas abiertas que muestran métricas. @ObservationIgnored porque las vistas no lo pintan.
    @ObservationIgnored private var openViews = 0
    @ObservationIgnored private var secondsSinceLastRead = 0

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

    /// Lo llaman las vistas con métricas al aparecer.
    func viewOpened() {
        openViews += 1
        // Se leen al momento para no enseñar datos viejos hasta la siguiente lectura.
        if openViews == 1, metricsEnabled {
            readStats()
            // La siguiente llega al segundo aunque la frecuencia sea menor: la CPU, la red y el disco
            // necesitan dos lecturas para dar un valor real.
            secondsSinceLastRead = refreshSeconds - 1
        }
    }

    /// Lo llaman las vistas con métricas al desaparecer.
    func viewClosed() {
        openViews -= 1
    }

    private func update() {
        // Solo se asigna si ha cambiado, para que el notch recogido no se redibuje cada segundo.
        let music = musicReader.read()
        if music != nowPlaying {
            nowPlaying = music
        }

        clipboard.update()

        guard openViews > 0, metricsEnabled else { return }
        secondsSinceLastRead += 1
        if secondsSinceLastRead >= refreshSeconds {
            readStats()
        }
    }

    private func readStats() {
        secondsSinceLastRead = 0

        var newStats = SystemStats()
        let cpu = cpuReader.readUsage()
        newStats.cpuUsage = cpu.total
        newStats.coreUsages = cpu.cores
        newStats.memoryUsed = memoryReader.readUsedMemory()
        newStats.memoryTotal = memoryReader.totalMemory
        newStats.gpuUsage = gpuReader.readUsage()

        let diskSpace = diskReader.readSpace()
        newStats.diskFree = diskSpace.free
        newStats.diskTotal = diskSpace.total

        let networkSpeed = networkReader.readSpeed()
        newStats.networkDownloadSpeed = networkSpeed.download
        newStats.networkUploadSpeed = networkSpeed.upload

        let temperatures = temperatureReader.readTemperatures()
        newStats.chipTemperature = temperatures.chip
        newStats.batteryTemperature = temperatures.battery

        stats = newStats
    }
}
