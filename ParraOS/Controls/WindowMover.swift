import AppKit

/// Coloca la ventana que se está usando, sea de la app que sea. Necesita el permiso de Accesibilidad.
enum WindowMover {
    static func move(to position: WindowPosition) {
        guard Accessibility.request(), let window = activeWindow(), let frame = frame(of: window) else { return }

        let areas = NSScreen.screens.map { (screen: $0.frame, visible: $0.visibleFrame) }
        guard let area = areas.max(by: { overlap($0.screen, frame) < overlap($1.screen, frame) })?.visible else { return }

        let newFrame = position.frame(for: frame, in: area)
        // El tamaño se cambia antes y después de mover: macOS lo recorta si la ventana no cabe en el sitio de ese momento.
        change(window, size: newFrame.size)
        change(window, origin: flipped(newFrame).origin)
        change(window, size: newFrame.size)
    }

    /// Accesibilidad cuenta la Y desde arriba de la pantalla principal y AppKit desde abajo. Sirve en los dos sentidos.
    static func flipped(_ frame: CGRect, mainScreenHeight: CGFloat = NSScreen.screens[0].frame.height) -> CGRect {
        CGRect(x: frame.minX, y: mainScreenHeight - frame.maxY, width: frame.width, height: frame.height)
    }

    /// Superficie de la ventana que está en esa pantalla.
    private static func overlap(_ screen: CGRect, _ window: CGRect) -> CGFloat {
        let common = screen.intersection(window)
        return common.width * common.height
    }

    private static func activeWindow() -> AXUIElement? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        // Si la app está colgada no se la espera más de un segundo.
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 1)

        var window: CFTypeRef?
        AXUIElementCopyAttributeValue(AXUIElementCreateApplication(app.processIdentifier), kAXFocusedWindowAttribute as CFString, &window)
        return window as! AXUIElement?
    }

    private static func frame(of window: AXUIElement) -> CGRect? {
        var position: CFTypeRef?
        var size: CFTypeRef?
        AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &position)
        AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &size)
        guard let position, let size else { return nil }

        var frame = CGRect.zero
        AXValueGetValue(position as! AXValue, .cgPoint, &frame.origin)
        AXValueGetValue(size as! AXValue, .cgSize, &frame.size)
        return flipped(frame)
    }

    private static func change(_ window: AXUIElement, origin: CGPoint) {
        var origin = origin
        guard let value = AXValueCreate(.cgPoint, &origin) else { return }
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, value)
    }

    private static func change(_ window: AXUIElement, size: CGSize) {
        var size = size
        guard let value = AXValueCreate(.cgSize, &size) else { return }
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, value)
    }
}
