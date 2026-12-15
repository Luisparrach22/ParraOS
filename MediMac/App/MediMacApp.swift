import SwiftUI

@main
struct MediMacApp: App {
    @State private var monitor = SystemMonitor()

    var body: some Scene {
        MenuBarExtra("MediMac", systemImage: "gauge.medium") {
            MenuBarView(monitor: monitor)
        }
        // Estilo ventana: con el estilo menú SwiftUI no refresca los valores mientras está abierto.
        .menuBarExtraStyle(.window)
    }
}
