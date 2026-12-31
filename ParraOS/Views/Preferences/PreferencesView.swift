import SwiftUI

/// Contenido de la ventana de Preferencias, con una pestaña por apartado.
struct PreferencesView: View {
    let monitor: SystemMonitor
    let pomodoro: PomodoroTimer
    let controls: AppControls

    var body: some View {
        TabView {
            GeneralPreferences(pomodoro: pomodoro)
                .tabItem { Label("General", systemImage: "gearshape") }
            AppearancePreferences()
                .tabItem { Label("Apariencia", systemImage: "circle.lefthalf.filled") }
            MonitorPreferences(monitor: monitor)
                .tabItem { Label("Monitor", systemImage: "gauge.with.dots.needle.50percent") }
            ClipboardPreferences(clipboard: monitor.clipboard)
                .tabItem { Label("Portapapeles", systemImage: "doc.on.clipboard") }
            ShortcutPreferences(shortcuts: controls.shortcuts)
                .tabItem { Label("Atajos", systemImage: "keyboard") }
            WindowPreferences(dragger: controls.windowDragger, manager: controls.windowManager, shortcuts: controls.shortcuts, switcher: controls.windowSwitcher)
                .tabItem { Label("Ventanas", systemImage: "macwindow") }
            AppBlockerPreferences(appBlocker: controls.appBlocker)
                .tabItem { Label("Bloqueo", systemImage: "nosign") }
            DiskCleanPreferences(cleaner: controls.diskCleaner)
                .tabItem { Label("Limpieza", systemImage: "trash") }
        }
        .padding()
        .frame(width: 680, height: 420)
    }
}
