import AppKit

// Funciones privadas de macOS, las mismas que usan apps como AltTab. Apple no las documenta.
// La captura pública (ScreenCaptureKit) falla con las ventanas que están en otros escritorios.
@_silgen_name("_AXUIElementGetWindow")
private func _AXUIElementGetWindow(_ element: AXUIElement, _ windowID: UnsafeMutablePointer<CGWindowID>) -> AXError
@_silgen_name("CGSMainConnectionID")
private func CGSMainConnectionID() -> UInt32
@_silgen_name("CGSGetActiveSpace")
private func CGSGetActiveSpace(_ connection: UInt32) -> Int
@_silgen_name("CGSCopySpacesForWindows")
private func CGSCopySpacesForWindows(_ connection: UInt32, _ mask: UInt32, _ windowIDs: CFArray) -> Unmanaged<CFArray>?
@_silgen_name("CGSHWCaptureWindowList")
private func CGSHWCaptureWindowList(_ connection: UInt32, _ windowIDs: UnsafeMutablePointer<CGWindowID>, _ count: UInt32, _ options: UInt32) -> Unmanaged<CFArray>?

/// Lee las ventanas abiertas de una app con su miniatura, y las trae al frente.
enum DockWindowReader {
    /// Tamaño máximo de las miniaturas en la vista.
    static let thumbnailSize = CGSize(width: 200, height: 125)

    /// Al ser async no se ejecuta en el hilo principal, así que la app no se bloquea mientras captura.
    static func readWindows(of app: NSRunningApplication) async -> [DockWindow] {
        var windows = windowsOnCurrentSpace(of: app)
        windows += windowsOnOtherSpaces(of: app, excluding: windows.map(\.id))

        // Sin permiso no se intenta, porque macOS volvería a mostrar el aviso cada vez.
        guard CGPreflightScreenCaptureAccess() else { return windows }
        for index in windows.indices {
            // Se deja de capturar si el cursor ya está en otro icono.
            if Task.isCancelled { return [] }
            windows[index].image = capture(windows[index].id)
        }
        return windows
    }

    /// Trae una ventana al frente, aunque esté minimizada o la app oculta.
    static func focus(_ window: DockWindow, of app: NSRunningApplication) {
        app.unhide()
        // activate() no siempre funciona desde una app en segundo plano; con Accesibilidad sí.
        // Si la ventana está en otro escritorio, macOS cambia a él.
        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetAttributeValue(appElement, kAXFrontmostAttribute as CFString, kCFBooleanTrue)

        if let element = window.element {
            AXUIElementSetAttributeValue(element, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
            AXUIElementPerformAction(element, kAXRaiseAction as CFString)
        }
    }

    /// Lee un atributo de Accesibilidad, o nil si el elemento no lo tiene.
    static func attribute(_ name: String, of element: AXUIElement) -> AnyObject? {
        var value: CFTypeRef?
        AXUIElementCopyAttributeValue(element, name as CFString, &value)
        return value
    }

    /// Ventanas del escritorio actual, también las minimizadas.
    private static func windowsOnCurrentSpace(of app: NSRunningApplication) -> [DockWindow] {
        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        // Si la app no responde se deja de esperar pronto (por defecto serían 6 segundos).
        AXUIElementSetMessagingTimeout(appElement, 0.5)
        let elements = attribute(kAXWindowsAttribute, of: appElement) as? [AXUIElement] ?? []

        var windows: [DockWindow] = []
        for element in elements {
            var windowID: CGWindowID = 0
            guard attribute(kAXSubroleAttribute, of: element) as? String == kAXStandardWindowSubrole,
                  _AXUIElementGetWindow(element, &windowID) == .success else { continue }
            let title = attribute(kAXTitleAttribute, of: element) as? String ?? ""
            windows.append(DockWindow(id: windowID, title: title, element: element))
        }
        return windows
    }

    /// Ventanas que están en otros escritorios o a pantalla completa.
    private static func windowsOnOtherSpaces(of app: NSRunningApplication, excluding knownIDs: [CGWindowID]) -> [DockWindow] {
        let list = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as? [[CFString: Any]] ?? []
        let connection = CGSMainConnectionID()
        let activeSpace = CGSGetActiveSpace(connection)

        var windows: [DockWindow] = []
        for info in list {
            // La capa 0 es la de las ventanas normales. Las muy bajas son piezas internas, como barras de menú.
            guard info[kCGWindowOwnerPID] as? pid_t == app.processIdentifier,
                  info[kCGWindowLayer] as? Int == 0,
                  let windowID = info[kCGWindowNumber] as? CGWindowID, !knownIDs.contains(windowID),
                  let bounds = info[kCGWindowBounds] as? [String: Double], bounds["Height"] ?? 0 > 100 else { continue }

            // Las ventanas ocultas de las apps no tienen título, o no están en un único escritorio (máscara 7: todos).
            let spaces = CGSCopySpacesForWindows(connection, 7, [windowID] as CFArray)?.takeRetainedValue() as? [Int] ?? []
            guard let title = info[kCGWindowName] as? String, !title.isEmpty,
                  spaces.count == 1, spaces[0] != activeSpace else { continue }
            windows.append(DockWindow(id: windowID, title: title, element: nil))
        }
        return windows
    }

    /// Captura una ventana y la reduce al tamaño de la miniatura, para no guardar la imagen entera (unos 20 MB).
    private static func capture(_ windowID: CGWindowID) -> NSImage? {
        var windowIDs = [windowID]
        // Opciones de máxima resolución (1 << 8) y ventana entera, sin recortar (1 << 11).
        let images = CGSHWCaptureWindowList(CGSMainConnectionID(), &windowIDs, 1, 1 << 8 | 1 << 11)?.takeRetainedValue() as? [CGImage]
        guard let image = images?.first else { return nil }

        // El doble de píxeles que de puntos, para que se vea nítida en pantallas Retina.
        let scale = min(thumbnailSize.width * 2 / CGFloat(image.width), thumbnailSize.height * 2 / CGFloat(image.height), 1)
        let size = CGSize(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
        let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.draw(image, in: CGRect(origin: .zero, size: size))
        guard let thumbnail = context?.makeImage() else { return nil }
        return NSImage(cgImage: thumbnail, size: CGSize(width: size.width / 2, height: size.height / 2))
    }
}
