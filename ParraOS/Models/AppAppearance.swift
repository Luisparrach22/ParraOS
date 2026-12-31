import AppKit

/// Apariencia de la app elegida en Preferencias.
enum AppAppearance: String, CaseIterable {
    static let key = "appearance"

    case system, light, dark

    var name: String {
        switch self {
        case .system: "Como el sistema"
        case .light: "Claro"
        case .dark: "Oscuro"
        }
    }

    /// Cambia el panel y las ventanas. Con nil, macOS usa el modo del sistema.
    func apply() {
        switch self {
        case .system: NSApplication.shared.appearance = nil
        case .light: NSApplication.shared.appearance = NSAppearance(named: .aqua)
        case .dark: NSApplication.shared.appearance = NSAppearance(named: .darkAqua)
        }
    }

    /// Aplica la que se eligió la última vez.
    static func applySaved() {
        let saved = UserDefaults.standard.string(forKey: key) ?? ""
        AppAppearance(rawValue: saved)?.apply()
    }
}
