import SwiftUI

@main
struct ParraOSApp: App {
    // La App se crea una sola vez al arrancar, así que basta con constantes.
    private let monitor = SystemMonitor()
    private let pomodoro = PomodoroTimer()
    private let dockPreview = DockPreviewController()
    // Se guarda aquí para que el notch siga vivo mientras la app esté abierta.
    private let notchController: NotchController

    init() {
        notchController = NotchController(monitor: monitor, pomodoro: pomodoro)
    }

    var body: some Scene {
        MenuBarExtra("ParraOS", image: "MenuBarIcon") {
            MenuBarView(monitor: monitor, pomodoro: pomodoro, dockPreview: dockPreview)
        }
        // Estilo ventana: con el estilo menú SwiftUI no refresca los valores mientras está abierto.
        .menuBarExtraStyle(.window)
    }
}
