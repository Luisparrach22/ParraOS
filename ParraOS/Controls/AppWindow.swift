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
        guard let window = Self.all(of: info.pid).first(where: { $0.frame?.isClose(to: info.frame) == true }) else { return nil }
        self = window
    }

    /// Ventanas de la app en este escritorio, también las minimizadas y las ocultas.
    static func all(of pid: pid_t) -> [AppWindow] {
        var windows: CFTypeRef?
        AXUIElementCopyAttributeValue(appElement(pid), kAXWindowsAttribute as CFString, &windows)
        return (windows as? [AXUIElement] ?? []).map(AppWindow.init(element:))
    }

    var title: String {
        attribute(kAXTitleAttribute) as? String ?? ""
    }

    /// Ventana normal o diálogo, como las de ajustes de algunas apps. Los paneles de herramientas no se eligen por separado.
    var isSelectable: Bool {
        let subrole = attribute(kAXSubroleAttribute) as? String
        return subrole == kAXStandardWindowSubrole || subrole == kAXDialogSubrole
    }

    var isMinimized: Bool {
        attribute(kAXMinimizedAttribute) as? Bool ?? false
    }

    /// Pestañas de la ventana. Puede tardar, porque hay que buscarlas dentro de ella.
    func tabs() -> [WindowTab] {
        WindowTab.read(from: element)
    }

    /// En coordenadas de AppKit, con la Y hacia arriba.
    var frame: CGRect? {
        guard let position = attribute(kAXPositionAttribute), let size = attribute(kAXSizeAttribute) else { return nil }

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

    /// La trae al frente, aunque esté minimizada o su app esté oculta.
    func focus() {
        var pid: pid_t = 0
        AXUIElementGetPid(element, &pid)
        AXUIElementSetAttributeValue(element, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
        AXUIElementPerformAction(element, kAXRaiseAction as CFString)
        Self.activate(pid)
    }

    /// Activa la app. NSRunningApplication.activate no siempre funciona desde una app en segundo plano; con Accesibilidad sí.
    static func activate(_ pid: pid_t) {
        NSRunningApplication(processIdentifier: pid)?.unhide()
        AXUIElementSetAttributeValue(appElement(pid), kAXFrontmostAttribute as CFString, kCFBooleanTrue)
    }

    private func attribute(_ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        AXUIElementCopyAttributeValue(element, name as CFString, &value)
        return value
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
        // Si la app está colgada no se la espera más de medio segundo.
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 0.5)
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
