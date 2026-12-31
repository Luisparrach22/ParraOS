import AppKit
import Carbon.HIToolbox

/// Combinación de teclas, por ejemplo ⌃⌥P.
struct Shortcut: Codable, Equatable {
    let keyCode: Int
    /// Teclas ⌃⌥⇧⌘ pulsadas, con los valores de Carbon.
    let modifiers: Int
    /// Nombre de la tecla para enseñarlo, por ejemplo "P" o "←".
    let key: String

    init(keyCode: Int, modifiers: Int, key: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.key = key
    }

    /// Atajo que se está pulsando, o nil si no lleva ⌃, ⌥ o ⌘: sin ellas se bloquearía una tecla normal.
    init?(event: NSEvent) {
        var modifiers = 0
        if event.modifierFlags.contains(.control) { modifiers |= controlKey }
        if event.modifierFlags.contains(.option) { modifiers |= optionKey }
        if event.modifierFlags.contains(.command) { modifiers |= cmdKey }
        guard modifiers != 0 else { return nil }
        if event.modifierFlags.contains(.shift) { modifiers |= shiftKey }

        let keyCode = Int(event.keyCode)
        let key = Self.specialKeys[keyCode] ?? event.characters(byApplyingModifiers: [])?.uppercased() ?? ""
        self.init(keyCode: keyCode, modifiers: modifiers, key: key)
    }

    /// Dice si se siguen pulsando las teclas ⌃⌥⇧⌘ del atajo.
    func isHeld(_ flags: NSEvent.ModifierFlags) -> Bool {
        (modifiers & controlKey == 0 || flags.contains(.control))
            && (modifiers & optionKey == 0 || flags.contains(.option))
            && (modifiers & shiftKey == 0 || flags.contains(.shift))
            && (modifiers & cmdKey == 0 || flags.contains(.command))
    }

    /// Por ejemplo "⌃⌥P", en el orden que usa macOS.
    var text: String {
        var text = ""
        if modifiers & controlKey != 0 { text += "⌃" }
        if modifiers & optionKey != 0 { text += "⌥" }
        if modifiers & shiftKey != 0 { text += "⇧" }
        if modifiers & cmdKey != 0 { text += "⌘" }
        return text + key
    }

    // Teclas que no escriben un carácter visible.
    private static let specialKeys = [
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Space: "Espacio", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Escape: "⎋", kVK_Delete: "⌫"
    ]
}
