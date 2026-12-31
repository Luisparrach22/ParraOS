import SwiftUI

/// Panel que se abre al pulsar el icono de la barra de menú: medidores de consumo, controles rápidos,
/// pomodoro y portapapeles.
struct MenuBarView: View {
    let monitor: SystemMonitor
    let pomodoro: PomodoroTimer
    let controls: AppControls
    /// Abre la ventana de procesos con ese orden.
    let openProcesses: (KeyPathComparator<ProcessRow>) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if monitor.metricsEnabled {
                metrics
            }

            ControlsView(controls: controls)
                .card()

            PomodoroView(pomodoro: pomodoro)
                .card()

            ClipboardView(clipboard: monitor.clipboard)
                .card()
        }
        .font(.system(size: 12))
        .monospacedDigit()
        .padding(12)
        .frame(width: 280)
        // Textos secundarios más marcados que los del sistema, que sobre el cristal casi no se leen.
        .foregroundStyle(Color.primary, Color.primary.opacity(0.75), Color.primary.opacity(0.5))
        .panelBackground()
        .onAppear { monitor.viewOpened() }
        .onDisappear { monitor.viewClosed() }
    }

    /// Medidores, núcleos y filas con el resto de métricas.
    @ViewBuilder
    private var metrics: some View {
        let stats = monitor.stats

        VStack(alignment: .leading, spacing: 10) {
            Text("ParraOS")
                .font(.headline)

            HStack {
                Button { openProcesses(KeyPathComparator(\.cpu, order: .reverse)) } label: {
                    GaugeView(title: "CPU", percent: stats.cpuUsage)
                }
                .help("Ver los procesos")
                Spacer()
                GaugeView(title: "GPU", percent: stats.gpuUsage)
                Spacer()
                Button { openProcesses(KeyPathComparator(\.memory, order: .reverse)) } label: {
                    GaugeView(title: "RAM", percent: stats.memoryUsage)
                }
                .help("Ver los procesos")
            }
            .buttonStyle(.plain)

            CoresView(usages: stats.coreUsages)
        }
        .card()

        VStack(spacing: 8) {
            row("Memoria", icon: "memorychip", value: Formatters.memory(used: stats.memoryUsed, total: stats.memoryTotal))
            row("Disco", icon: "internaldrive", value: Formatters.disk(free: stats.diskFree, total: stats.diskTotal))
            row("Bajada", icon: "arrow.down", value: Formatters.speed(stats.networkDownloadSpeed))
            row("Subida", icon: "arrow.up", value: Formatters.speed(stats.networkUploadSpeed))
            row("Chip", icon: "thermometer.medium", value: Formatters.temperature(stats.chipTemperature))
            row("Batería", icon: "battery.75percent", value: Formatters.temperature(stats.batteryTemperature))
        }
        .card()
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
