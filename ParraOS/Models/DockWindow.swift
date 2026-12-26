import AppKit

/// Ventana abierta de una app, para la vista previa del Dock.
struct DockWindow: Identifiable {
    let id: CGWindowID
    let title: String
    /// Referencia de Accesibilidad, que sirve para traer la ventana al frente.
    /// Es nil si está en otro escritorio, porque Accesibilidad solo ve las del actual.
    let element: AXUIElement?
    /// Miniatura, o nil si no se ha podido capturar: sin permiso de grabación, o si el Organizador
    /// visual tiene la ventana apartada a un lado.
    var image: NSImage?
}
