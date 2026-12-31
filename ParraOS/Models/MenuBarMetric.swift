/// Métricas que se pueden ver siempre en la barra de menú, junto al icono.
enum MenuBarMetric: String, CaseIterable {
    case cpu, gpu, memory, temperature, disk

    var name: String {
        switch self {
        case .cpu: "CPU"
        case .gpu: "GPU"
        case .memory: "Memoria"
        case .temperature: "Temperatura del chip"
        case .disk: "Disco libre"
        }
    }

    /// Texto corto, porque en la barra de menú hay poco sitio.
    func text(_ stats: SystemStats) -> String {
        switch self {
        case .cpu: "CPU \(Formatters.percent(stats.cpuUsage))"
        case .gpu: "GPU \(Formatters.percent(stats.gpuUsage))"
        case .memory: "RAM \(Formatters.percent(stats.memoryUsage))"
        case .temperature: Formatters.temperature(stats.chipTemperature)
        case .disk: Formatters.freeDisk(stats.diskFree)
        }
    }
}
