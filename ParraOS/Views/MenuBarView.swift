import SwiftUI

/// Panel que se abre al pulsar el icono de la barra de menú: métricas, pomodoro y portapapeles.
struct MenuBarView: View {
    let monitor: SystemMonitor
    let pomodoro: PomodoroTimer

    var body: some View {
        let stats = monitor.stats

        VStack(alignment: .leading, spacing: 8) {
            Text("ParraOS")
                .font(.headline)

            Divider()

            LabeledContent("CPU", value: Formatters.percent(stats.cpuUsage))
            LabeledContent("RAM", value: Formatters.memory(used: stats.memoryUsed, total: stats.memoryTotal))
            LabeledContent("GPU", value: Formatters.percent(stats.gpuUsage))
            LabeledContent("Bajada", value: Formatters.speed(stats.networkDownloadSpeed))
            LabeledContent("Subida", value: Formatters.speed(stats.networkUploadSpeed))
            LabeledContent("Temp. chip", value: Formatters.temperature(stats.chipTemperature))
            LabeledContent("Temp. batería", value: Formatters.temperature(stats.batteryTemperature))

            Divider()

            PomodoroView(pomodoro: pomodoro)

            Divider()

            ClipboardView(clipboard: monitor.clipboard)
        }
        .monospacedDigit()
        .padding()
        .frame(width: 260)
        .onAppear { monitor.viewOpened() }
        .onDisappear { monitor.viewClosed() }
    }
}
