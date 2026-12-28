import SwiftUI

/// Panel que se abre al pulsar el icono de la barra de menú: medidores de consumo, pomodoro, portapapeles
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
                .padding(.leading, 4)

            HStack {
                GaugeView(title: "CPU", percent: stats.cpuUsage)
                Spacer()
                GaugeView(title: "GPU", percent: stats.gpuUsage)
                Spacer()
                GaugeView(title: "RAM", percent: stats.memoryUsage)
            }
            .card()

            VStack(spacing: 8) {
                row("Memoria", icon: "memorychip", value: Formatters.memory(used: stats.memoryUsed, total: stats.memoryTotal))
                row("Bajada", icon: "arrow.down", value: Formatters.speed(stats.networkDownloadSpeed))
                row("Subida", icon: "arrow.up", value: Formatters.speed(stats.networkUploadSpeed))
                row("Chip", icon: "thermometer.medium", value: Formatters.temperature(stats.chipTemperature))
                row("Batería", icon: "battery.75percent", value: Formatters.temperature(stats.batteryTemperature))
            }
            .card()

            PomodoroView(pomodoro: pomodoro)
                .card()

            ClipboardView(clipboard: monitor.clipboard)
                .card()

            VStack(alignment: .leading, spacing: 8) {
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
            .card()
        }
        .font(.system(size: 12))
        .monospacedDigit()
        .padding(12)
        .frame(width: 280)
        .onAppear {
            monitor.viewOpened()
            // Por si se ha dado el permiso después de activar la vista previa.
            dockPreview.start()
        }
        .onDisappear { monitor.viewClosed() }
    }

    /// Fila con icono y nombre a la izquierda y el valor a la derecha.
    private func row(_ title: String, icon: String, value: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                // Mismo ancho para todos los iconos, para que los nombres queden alineados.
                .frame(width: 16)
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
    }
}
