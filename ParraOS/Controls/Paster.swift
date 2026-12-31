import AppKit
import Carbon.HIToolbox

/// Pega lo que hay en el portapapeles en la app que se está usando, como si se pulsara ⌘V.
enum Paster {
    /// Necesita el permiso de Accesibilidad. Si no está, macOS lo pide y lo copiado queda listo para pegarlo a mano.
    static func paste() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        guard AXIsProcessTrustedWithOptions(options) else { return }

        // Se espera un momento a que la app recupere el teclado al cerrarse la ventana de ParraOS.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            for isDown in [true, false] {
                let event = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: isDown)
                // Solo ⌘, aunque se sigan pulsando las teclas del atajo.
                event?.flags = .maskCommand
                event?.post(tap: .cghidEventTap)
            }
        }
    }
}
