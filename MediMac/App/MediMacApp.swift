import SwiftUI

@main
struct MediMacApp: App {
    // La App se crea una sola vez al arrancar, así que basta con constantes.
    private let monitor = SystemMonitor()
    private let notchController: NotchController

    init() {
        notchController = NotchController(monitor: monitor)
    }

    var body: some Scene {
        MenuBarExtra("MediMac", systemImage: "gauge.medium") {
            MenuBarView(monitor: monitor, notchController: notchController)
        }
        // Estilo ventana: con el estilo menú SwiftUI no refresca los valores mientras está abierto.
        .menuBarExtraStyle(.window)
    }
}
