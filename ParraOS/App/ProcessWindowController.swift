import SwiftUI

/// Ventana con el consumo de cada proceso. Se abre desde los medidores del panel o con un atajo.
@MainActor
final class ProcessWindowController: NSObject, NSWindowDelegate {
    private let processMonitor = ProcessMonitor()
    // Se crea la primera vez que se abre y después se reutiliza.
    private lazy var window = makeWindow()

    /// Sin un orden se queda el que tenía.
    func open(sortedBy order: KeyPathComparator<ProcessRow>? = nil) {
        if let order {
            processMonitor.sortOrder = [order]
        }
        // La app no sale en el Dock: hay que activarla para que la ventana quede delante de las demás.
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        // Al abrirla con el atajo, macOS a veces no activa la app y se quedaría detrás.
        window.orderFrontRegardless()
    }

    /// También avisa al cerrarla, al minimizarla y cuando otra ventana la tapa entera: entonces no hace falta leer nada.
    func windowDidChangeOcclusionState(_ notification: Notification) {
        if window.occlusionState.contains(.visible) {
            processMonitor.start()
        } else {
            processMonitor.stop()
        }
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: ProcessesView(monitor: processMonitor)))
        window.title = "Procesos"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.setContentSize(NSSize(width: 720, height: 560))
        // Al cerrarla solo se oculta, para poder abrirla otra vez.
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        return window
    }
}
