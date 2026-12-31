import SwiftUI

/// Pestaña Monitor: activar las métricas y elegir cada cuánto se leen.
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
        }
        .formStyle(.grouped)
    }
}
