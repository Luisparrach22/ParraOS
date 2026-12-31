import AppKit

/// Ventana flotante sin bordes ni fondo, para vistas que traen su propio fondo de cristal.
/// Recibe el teclado sin activar ParraOS: la app que se estaba usando sigue siendo la activa.
final class FloatingPanel: NSPanel {
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
    }

    // Una ventana sin bordes no recibe el foco por defecto, y sin él no se sabría cuándo se pulsa fuera.
    override var canBecomeKey: Bool { true }
}
