import SwiftUI

/// Panel que se abre al pulsar el icono de la barra de menú: métricas, pomodoro, portapapeles
/// y el interruptor de la vista previa del Dock.
struct MenuBarView: View {
    let monitor: SystemMonitor
    let pomodoro: PomodoroTimer
    @Bindable var dockPreview: DockPreviewController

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

            Divider()

            Toggle(isOn: $dockPreview.isEnabled) {
                Text("Vista previa del Dock")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)
            .controlSize(.small)

            if dockPreview.isEnabled && dockPreview.needsPermission {
                Text("Da permiso a ParraOS en Accesibilidad y en Grabación de pantalla (Ajustes del Sistema → Privacidad y seguridad) y vuelve a abrir la app.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .monospacedDigit()
        .padding()
        .frame(width: 260)
        .onAppear {
            monitor.viewOpened()
            // Por si se ha dado el permiso después de activar la vista previa.
            dockPreview.start()
        }
        .onDisappear { monitor.viewClosed() }
    }
}
