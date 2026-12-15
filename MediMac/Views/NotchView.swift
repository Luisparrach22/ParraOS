import SwiftUI

/// Contenido del notch desplegado: la música (si suena algo) y debajo CPU, GPU y RAM con barra,
/// y la velocidad del disco con ↓ (lectura) y ↑ (escritura).
struct NotchView: View {
    let monitor: SystemMonitor

    var body: some View {
        let stats = monitor.stats

        VStack(spacing: 10) {
            if let nowPlaying = monitor.nowPlaying {
                MusicView(nowPlaying: nowPlaying)
                Divider()
            }

            MetricView(title: "CPU", value: Formatters.percent(stats.cpuUsage), percent: stats.cpuUsage)
            MetricView(title: "GPU", value: Formatters.percent(stats.gpuUsage), percent: stats.gpuUsage)
            MetricView(title: "RAM", value: Formatters.memory(used: stats.memoryUsed, total: stats.memoryTotal), percent: stats.memoryUsage)

            HStack {
                Text("Disco")
                    .foregroundStyle(.secondary)
                Spacer()
                Text("↓ \(Formatters.speed(stats.diskReadSpeed))")
                Text("↑ \(Formatters.speed(stats.diskWriteSpeed))")
            }
            .monospacedDigit()
        }
        .font(.system(size: 12))
        .frame(width: 300)
    }
}
