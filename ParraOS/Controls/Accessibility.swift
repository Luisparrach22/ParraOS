import ApplicationServices

/// Permiso de Accesibilidad, que hace falta para pegar, bloquear el teclado y mover ventanas de otras apps.
enum Accessibility {
    /// Dice si ya está concedido. Si no, macOS enseña el aviso para concederlo en Ajustes del Sistema.
    static func request() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }
}
