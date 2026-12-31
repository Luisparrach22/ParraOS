import SwiftUI

/// Contenido del notch desplegado: la música (si suena algo), el pomodoro y debajo CPU, GPU y RAM con barra,
/// la velocidad de internet con ↓ (bajada) y ↑ (subida) y las temperaturas.
struct NotchView: View {
    let monitor: SystemMonitor
    let pomodoro: PomodoroTimer

    var body: some View {
        VStack(spacing: 10) {
            if let nowPlaying = monitor.nowPlaying {
                MusicView(nowPlaying: nowPlaying)
                Divider()
            }

            PomodoroView(pomodoro: pomodoro)
            if monitor.metricsEnabled {
                metrics
            }
        }
        .font(.system(size: 12))
        .frame(width: 300)
        // La librería pone una máscara y una sombra a todo el notch, y macOS las recalcula con la GPU
        // cada vez que cambia una cifra. Dibujar el contenido como una sola imagen lo abarata (del ~43 % al ~23 %).
        // Por eso las barras de MetricView son de SwiftUI: los ProgressView no se pueden dibujar así.
        .drawingGroup()
        .onAppear { monitor.viewOpened() }
        .onDisappear { monitor.viewClosed() }
    }

    @ViewBuilder
    private var metrics: some View {
        let stats = monitor.stats

        Divider()

        MetricView(title: "CPU", value: Formatters.percent(stats.cpuUsage), percent: stats.cpuUsage)
        MetricView(title: "GPU", value: Formatters.percent(stats.gpuUsage), percent: stats.gpuUsage)
        MetricView(title: "RAM", value: Formatters.memory(used: stats.memoryUsed, total: stats.memoryTotal), percent: stats.memoryUsage)

        Group {
            HStack {
                Text("Red")
                    .foregroundStyle(.secondary)
                Spacer()
                Text("↓ \(Formatters.speed(stats.networkDownloadSpeed))")
                Text("↑ \(Formatters.speed(stats.networkUploadSpeed))")
            }

            HStack {
                Text("Temperatura")
                    .foregroundStyle(.secondary)
                Spacer()
                Text("Chip \(Formatters.temperature(stats.chipTemperature))")
                Text("Batería \(Formatters.temperature(stats.batteryTemperature))")
            }
        }
        .monospacedDigit()
    }
}
