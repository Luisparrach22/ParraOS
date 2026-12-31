import Carbon.HIToolbox

/// Acciones que se pueden lanzar con un atajo desde cualquier app.
enum ShortcutAction: String, CaseIterable {
    case openPanel, openClipboard, pastePlainText, dimMore, dimLess

    var name: String {
        switch self {
        case .openPanel: "Abrir el panel"
        case .openClipboard: "Abrir el portapapeles"
        case .pastePlainText: "Pegar lo último como texto plano"
        case .dimMore: "Bajar el brillo de los monitores"
        case .dimLess: "Subir el brillo de los monitores"
        }
    }

    /// Atajo inicial. Los que no tienen se pueden poner en Preferencias.
    var defaultShortcut: Shortcut? {
        switch self {
        case .openPanel: Shortcut(keyCode: kVK_ANSI_P, modifiers: controlKey | optionKey, key: "P")
        case .openClipboard: Shortcut(keyCode: kVK_ANSI_V, modifiers: shiftKey | cmdKey, key: "V")
        case .pastePlainText: Shortcut(keyCode: kVK_ANSI_V, modifiers: controlKey, key: "V")
        case .dimMore, .dimLess: nil
        }
    }
}
