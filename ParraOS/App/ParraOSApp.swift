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
        addRightClickMenu()
    }

    var body: some Scene {
        MenuBarExtra("ParraOS", image: "MenuBarIcon") {
            MenuBarView(monitor: monitor, pomodoro: pomodoro, dockPreview: dockPreview)
        }
        // Estilo ventana: con el estilo menú SwiftUI no refresca los valores mientras está abierto.
        .menuBarExtraStyle(.window)
    }

    /// Menú de opciones al hacer clic derecho en el icono de la barra. MenuBarExtra no lo permite,
    /// así que se detecta el clic sobre la ventana del icono, que es de la clase NSStatusBarWindow.
    private func addRightClickMenu() {
        NSEvent.addLocalMonitorForEvents(matching: .rightMouseDown) { event in
            guard event.window?.className == "NSStatusBarWindow", let icon = event.window?.contentView else { return event }

            let menu = NSMenu()
            menu.addItem(withTitle: "Salir de ParraOS", action: #selector(NSApplication.terminate), keyEquivalent: "")
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: -6), in: icon)
            // nil: el clic ya está atendido.
            return nil
        }
    }
}
