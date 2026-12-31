import SwiftUI

/// Contenido de la ventana de Preferencias, con una pestaña por apartado.
struct PreferencesView: View {
    let monitor: SystemMonitor
    let pomodoro: PomodoroTimer

    var body: some View {
        TabView {
            GeneralPreferences(pomodoro: pomodoro)
                .tabItem { Label("General", systemImage: "gearshape") }
            MonitorPreferences(monitor: monitor)
                .tabItem { Label("Monitor", systemImage: "gauge.with.dots.needle.50percent") }
            ClipboardPreferences(clipboard: monitor.clipboard)
                .tabItem { Label("Portapapeles", systemImage: "doc.on.clipboard") }
        }
        .padding()
        .frame(width: 460, height: 340)
    }
}
