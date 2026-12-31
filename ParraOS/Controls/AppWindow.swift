import AppKit

/// Ventana de otra app, que se puede mover con el permiso de Accesibilidad.
struct AppWindow {
    private let element: AXUIElement

    /// La ventana que se está usando.
    static func active() -> AppWindow? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        var window: CFTypeRef?
        AXUIElementCopyAttributeValue(appElement(app.processIdentifier), kAXFocusedWindowAttribute as CFString, &window)
        return window.map { AppWindow(element: $0 as! AXUIElement) }
    }

    private init(element: AXUIElement) {
        self.element = element
    }

    /// Busca en su app la ventana que está en ese sitio. Accesibilidad no usa el identificador del servidor de ventanas.
    init?(_ info: WindowInfo) {
        var windows: CFTypeRef?
        AXUIElementCopyAttributeValue(Self.appElement(info.pid), kAXWindowsAttribute as CFString, &windows)
        let window = (windows as? [AXUIElement])?.map(AppWindow.init(element:)).first { $0.frame?.isClose(to: info.frame) == true }
        guard let window else { return nil }
        self = window
    }

    var title: String {
        var title: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &title)
        return title as? String ?? ""
    }

    /// En coordenadas de AppKit, con la Y hacia arriba.
    var frame: CGRect? {
        var position: CFTypeRef?
        var size: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &position)
        AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &size)
        guard let position, let size else { return nil }

        var frame = CGRect.zero
        AXValueGetValue(position as! AXValue, .cgPoint, &frame.origin)
        AXValueGetValue(size as! AXValue, .cgSize, &frame.size)
        return WindowInfo.flipped(frame)
    }

    func move(to frame: CGRect) {
        // El tamaño se cambia antes y después de mover: macOS lo recorta si la ventana no cabe en el sitio de ese momento.
        change(size: frame.size)
        change(origin: WindowInfo.flipped(frame).origin)
        change(size: frame.size)
    }

    /// La pone delante de las demás ventanas de su app.
    func focus() {
        AXUIElementPerformAction(element, kAXRaiseAction as CFString)
    }

    private func change(origin: CGPoint) {
        var origin = origin
        guard let value = AXValueCreate(.cgPoint, &origin) else { return }
        AXUIElementSetAttributeValue(element, kAXPositionAttribute as CFString, value)
    }

    private func change(size: CGSize) {
        var size = size
        guard let value = AXValueCreate(.cgSize, &size) else { return }
        AXUIElementSetAttributeValue(element, kAXSizeAttribute as CFString, value)
    }

    private static func appElement(_ pid: pid_t) -> AXUIElement {
        // Si la app está colgada no se la espera más de un segundo.
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 1)
        return AXUIElementCreateApplication(pid)
    }
}

extension CGRect {
    /// Compara con un margen, porque algunas apps redondean o dejan un hueco pequeño.
    func isClose(to other: CGRect, margin: CGFloat = 2) -> Bool {
        abs(minX - other.minX) <= margin && abs(minY - other.minY) <= margin
            && abs(maxX - other.maxX) <= margin && abs(maxY - other.maxY) <= margin
    }
}
