import ApplicationServices

/// Pestaña de una ventana de otra app.
struct WindowTab {
    let title: String
    let element: AXUIElement

    /// Cambia a la pestaña, igual que al pulsarla con el ratón.
    func select() {
        AXUIElementPerformAction(element, kAXPressAction as CFString)
    }

    /// Busca la barra de pestañas de la ventana y devuelve las que tiene. Cada app la pone en un sitio distinto,
    /// así que se recorren sus elementos por niveles, de fuera adentro.
    static func read(from window: AXUIElement) -> [WindowTab] {
        var level = [window]
        var visited = 0
        while !level.isEmpty, visited < 400 {
            var nextLevel: [AXUIElement] = []
            for element in level {
                visited += 1
                let role = attribute(kAXRoleAttribute, of: element) as? String ?? ""
                let children = attribute(kAXChildrenAttribute, of: element) as? [AXUIElement] ?? []
                if role == kAXTabGroupRole {
                    let tabs = children.filter { attribute(kAXRoleAttribute, of: $0) as? String == kAXRadioButtonRole }
                    // Con una sola no hay nada que elegir.
                    if tabs.count > 1 {
                        return tabs.map { WindowTab(title: title(of: $0), element: $0) }
                    }
                }
                // El contenido puede tener miles de elementos y ahí no está la barra de pestañas.
                if !contentRoles.contains(role) {
                    nextLevel += children
                }
            }
            level = nextLevel
        }
        return []
    }

    private static let contentRoles = ["AXWebArea", kAXTableRole, kAXOutlineRole, kAXListRole, kAXTextAreaRole, kAXBrowserRole]

    private static func title(of tab: AXUIElement) -> String {
        // Unas apps ponen el nombre en el título y otras en la descripción.
        for name in [kAXTitleAttribute, kAXDescriptionAttribute] {
            if let title = attribute(name, of: tab) as? String, !title.isEmpty {
                return title
            }
        }
        return "Pestaña sin título"
    }

    private static func attribute(_ name: String, of element: AXUIElement) -> CFTypeRef? {
        var value: CFTypeRef?
        AXUIElementCopyAttributeValue(element, name as CFString, &value)
        return value
    }
}
