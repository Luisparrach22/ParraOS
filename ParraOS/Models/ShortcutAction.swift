import Carbon.HIToolbox

/// Acciones que se pueden lanzar con un atajo desde cualquier app.
enum ShortcutAction: String, CaseIterable {
    case openPanel, dimMore, dimLess

    var name: String {
        switch self {
        case .openPanel: "Abrir el panel"
        case .dimMore: "Bajar el brillo de los monitores"
        case .dimLess: "Subir el brillo de los monitores"
        }
    }

    /// Atajo inicial. Los que no tienen se pueden poner en Preferencias.
    var defaultShortcut: Shortcut? {
        switch self {
        case .openPanel: Shortcut(keyCode: kVK_ANSI_P, modifiers: controlKey | optionKey, key: "P")
        case .dimMore, .dimLess: nil
        }
    }
}
