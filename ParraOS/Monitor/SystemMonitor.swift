import Foundation
import Observation

/// Coordina los lectores: revisa la música cada segundo y las métricas cada los segundos elegidos en Preferencias.
/// Es el único sitio de la app que se repite cada segundo; las vistas solo observan sus datos.
/// Por eso también revisa el portapapeles, en vez de tener otro temporizador para él.
/// Las métricas solo se leen mientras alguna vista las muestra (panel de la barra o notch desplegado),
/// para ahorrar batería. Con todo cerrado solo se leen las elegidas para la barra de menú. La música se lee siempre porque el notch recogido la necesita.
@Observable
final class SystemMonitor {
    static let metricsEnabledKey = "metricsEnabled"
    static let refreshSecondsKey = "refreshSeconds"
    static let menuBarMetricsKey = "menuBarMetrics"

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
    /// Métricas elegidas para la barra de menú. Se leen siempre, aunque el panel esté cerrado.
    var menuBarMetrics = (UserDefaults.standard.stringArray(forKey: menuBarMetricsKey) ?? []).compactMap(MenuBarMetric.init) {
        didSet {
            UserDefaults.standard.set(menuBarMetrics.map(\.rawValue), forKey: Self.menuBarMetricsKey)
            readStatsNow()
        }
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
        if !menuBarMetrics.isEmpty {
            readStatsNow()
        }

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
        if openViews == 1 {
            readStatsNow()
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

        guard metricsEnabled, openViews > 0 || !menuBarMetrics.isEmpty else { return }
        secondsSinceLastRead += 1
        if secondsSinceLastRead >= secondsBetweenReads {
            readStats()
        }
    }

    /// Con todo cerrado, la barra de menú se actualiza como mucho cada 5 segundos: leer es barato, pero
    /// macOS gasta un 1,7 % de CPU si su texto cambia cada segundo.
    private var secondsBetweenReads: Int {
        openViews > 0 ? refreshSeconds : max(refreshSeconds, 5)
    }

    /// Lee al momento, para no enseñar datos viejos, y otra vez al segundo siguiente: la CPU, la red y el disco
    /// necesitan dos lecturas para dar un valor real.
    private func readStatsNow() {
        guard metricsEnabled else { return }
        readStats()
        secondsSinceLastRead = secondsBetweenReads - 1
    }

    /// Con alguna vista abierta lee todo; si no, solo lo que se ve en la barra de menú.
    private func readStats() {
        secondsSinceLastRead = 0
        let readsAll = openViews > 0

        var newStats = stats
        if readsAll || menuBarMetrics.contains(.cpu) {
            let cpu = cpuReader.readUsage()
            newStats.cpuUsage = cpu.total
            newStats.coreUsages = cpu.cores
        }
        if readsAll || menuBarMetrics.contains(.memory) {
            newStats.memoryUsed = memoryReader.readUsedMemory()
            newStats.memoryTotal = memoryReader.totalMemory
        }
        if readsAll || menuBarMetrics.contains(.gpu) {
            newStats.gpuUsage = gpuReader.readUsage()
        }
        if readsAll || menuBarMetrics.contains(.disk) {
            let diskSpace = diskReader.readSpace()
            newStats.diskFree = diskSpace.free
            newStats.diskTotal = diskSpace.total
        }
        if readsAll || menuBarMetrics.contains(.temperature) {
            let temperatures = temperatureReader.readTemperatures()
            newStats.chipTemperature = temperatures.chip
            newStats.batteryTemperature = temperatures.battery
        }
        if readsAll {
            let networkSpeed = networkReader.readSpeed()
            newStats.networkDownloadSpeed = networkSpeed.download
            newStats.networkUploadSpeed = networkSpeed.upload
        }
        stats = newStats
    }
}
