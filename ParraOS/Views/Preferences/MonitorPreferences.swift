import SwiftUI

/// Pestaña Monitor: activar las métricas, cada cuánto se leen y cuáles se ven en la barra de menú.
struct MonitorPreferences: View {
    @Bindable var monitor: SystemMonitor

    var body: some View {
        Form {
            Toggle("Mostrar las métricas del sistema", isOn: $monitor.metricsEnabled)

            Picker("Actualizar cada", selection: $monitor.refreshSeconds) {
                Text("1 segundo").tag(1)
                Text("2 segundos").tag(2)
                Text("5 segundos").tag(5)
                Text("10 segundos").tag(10)
            }
            .disabled(!monitor.metricsEnabled)

            Section {
                ForEach(MenuBarMetric.allCases, id: \.self) { metric in
                    Toggle(metric.name, isOn: Binding(
                        get: { monitor.menuBarMetrics.contains(metric) },
                        set: { change(metric, to: $0) }
                    ))
                }
            } header: {
                Text("En la barra de menú")
            } footer: {
                Text("Se actualizan cada 5 segundos como mínimo, para gastar menos batería.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .disabled(!monitor.metricsEnabled)
        }
        .formStyle(.grouped)
    }

    private func change(_ metric: MenuBarMetric, to isOn: Bool) {
        // Se vuelve a hacer la lista entera para que siempre salgan en el mismo orden.
        monitor.menuBarMetrics = MenuBarMetric.allCases.filter {
            $0 == metric ? isOn : monitor.menuBarMetrics.contains($0)
        }
    }
}
