import Carbon.HIToolbox

/// Acciones que se pueden lanzar con un atajo desde cualquier app.
enum ShortcutAction: String, CaseIterable {
    case openPanel, openProcesses, openClipboard, pastePlainText, switchWindows, searchWindows, previousSpace, nextSpace, dimMore, dimLess, moveFiles
    case windowLeft, windowRight, windowFull, windowTopLeft, windowTopRight, windowBottomLeft, windowBottomRight
    case windowCenter, windowWidescreen, matchWindow, saveLayout

    var name: String {
        switch self {
        case .openPanel: "Abrir el panel"
        case .openProcesses: "Abrir los procesos"
        case .openClipboard: "Abrir el portapapeles"
        case .pastePlainText: "Pegar lo último como texto plano"
        case .switchWindows: "Cambiar de ventana"
        case .searchWindows: "Buscar ventanas y pestañas"
        case .previousSpace: "Escritorio anterior sin animación"
        case .nextSpace: "Escritorio siguiente sin animación"
        case .dimMore: "Bajar el brillo de los monitores"
        case .dimLess: "Subir el brillo de los monitores"
        case .moveFiles: "Mover los archivos del Finder"
        case .windowLeft: "Mitad izquierda"
        case .windowRight: "Mitad derecha"
        case .windowFull: "Pantalla completa"
        case .windowTopLeft: "Esquina superior izquierda"
        case .windowTopRight: "Esquina superior derecha"
        case .windowBottomLeft: "Esquina inferior izquierda"
        case .windowBottomRight: "Esquina inferior derecha"
        case .windowCenter: "Centrar"
        case .windowWidescreen: "Ajustar a 16:9"
        case .matchWindow: "Al sitio de otra ventana colocada"
        case .saveLayout: "Guardar la distribución"
        }
    }

    /// Atajo inicial. Los que no tienen se pueden poner en Preferencias.
    var defaultShortcut: Shortcut? {
        switch self {
        case .openPanel: Shortcut(keyCode: kVK_ANSI_P, modifiers: controlKey | optionKey, key: "P")
        case .openProcesses: Shortcut(keyCode: kVK_ANSI_A, modifiers: controlKey | optionKey, key: "A")
        case .openClipboard: Shortcut(keyCode: kVK_ANSI_V, modifiers: shiftKey | cmdKey, key: "V")
        case .pastePlainText: Shortcut(keyCode: kVK_ANSI_V, modifiers: controlKey, key: "V")
        case .switchWindows: Shortcut(keyCode: kVK_Tab, modifiers: optionKey, key: "⇥")
        case .searchWindows: Shortcut(keyCode: kVK_ANSI_S, modifiers: optionKey, key: "S")
        case .previousSpace: Shortcut(keyCode: kVK_LeftArrow, modifiers: controlKey | shiftKey, key: "←")
        case .nextSpace: Shortcut(keyCode: kVK_RightArrow, modifiers: controlKey | shiftKey, key: "→")
        case .dimMore, .dimLess: nil
        case .moveFiles: Shortcut(keyCode: kVK_ANSI_M, modifiers: controlKey | optionKey, key: "M")
        case .windowLeft: Shortcut(keyCode: kVK_LeftArrow, modifiers: controlKey | optionKey, key: "←")
        case .windowRight: Shortcut(keyCode: kVK_RightArrow, modifiers: controlKey | optionKey, key: "→")
        case .windowFull: Shortcut(keyCode: kVK_UpArrow, modifiers: controlKey | optionKey, key: "↑")
        case .windowTopLeft: Shortcut(keyCode: kVK_ANSI_U, modifiers: controlKey | optionKey, key: "U")
        case .windowTopRight: Shortcut(keyCode: kVK_ANSI_I, modifiers: controlKey | optionKey, key: "I")
        case .windowBottomLeft: Shortcut(keyCode: kVK_ANSI_J, modifiers: controlKey | optionKey, key: "J")
        case .windowBottomRight: Shortcut(keyCode: kVK_ANSI_K, modifiers: controlKey | optionKey, key: "K")
        case .windowCenter: Shortcut(keyCode: kVK_ANSI_C, modifiers: controlKey | optionKey, key: "C")
        case .windowWidescreen: Shortcut(keyCode: kVK_ANSI_F, modifiers: controlKey | optionKey, key: "F")
        case .matchWindow: Shortcut(keyCode: kVK_Space, modifiers: controlKey, key: "Espacio")
        case .saveLayout: Shortcut(keyCode: kVK_ANSI_G, modifiers: controlKey | optionKey, key: "G")
        }
    }

    /// Dónde coloca la ventana, o nil si la acción no es de ventanas.
    var windowPosition: WindowPosition? {
        switch self {
        case .windowLeft: .left
        case .windowRight: .right
        case .windowFull: .full
        case .windowTopLeft: .topLeft
        case .windowTopRight: .topRight
        case .windowBottomLeft: .bottomLeft
        case .windowBottomRight: .bottomRight
        case .windowCenter: .center
        case .windowWidescreen: .widescreen
        case .openPanel, .openProcesses, .openClipboard, .pastePlainText, .switchWindows, .searchWindows, .previousSpace, .nextSpace,
             .dimMore, .dimLess, .moveFiles, .matchWindow, .saveLayout: nil
        }
    }

    /// Las de ventanas salen en su propio apartado de Preferencias.
    var isForWindows: Bool {
        windowPosition != nil || self == .matchWindow || self == .saveLayout
    }
}
