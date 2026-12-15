import SwiftUI

@main
struct MediMacApp: App {
    // La App se crea una sola vez al arrancar, así que basta con constantes.
    private let monitor = SystemMonitor()
    // Se guarda aquí para que el notch siga vivo mientras la app esté abierta.
    private let notchController: NotchController

    init() {
        notchController = NotchController(monitor: monitor)
    }

    var body: some Scene {
        MenuBarExtra("MediMac", systemImage: "gauge.medium") {
            MenuBarView(monitor: monitor)
        }
        // Estilo ventana: con el estilo menú SwiftUI no refresca los valores mientras está abierto.
        .menuBarExtraStyle(.window)
    }
}
