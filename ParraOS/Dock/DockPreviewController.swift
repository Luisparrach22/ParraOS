import SwiftUI
import Combine

/// Muestra las ventanas abiertas de una app al pasar el cursor por su icono del Dock.
/// No pregunta continuamente dónde está el cursor: el Dock avisa (por Accesibilidad) cuando cambia
/// el icono señalado, y solo entonces se capturan las ventanas de esa app.
/// Únicamente mientras la vista previa está abierta se comprueba varias veces por segundo si hay que cerrarla.
@MainActor
@Observable
final class DockPreviewController {
    private static let enabledKey = "dockPreviewEnabled"

    /// La función necesita dos permisos, por eso viene desactivada y se piden al activarla.
    var isEnabled = UserDefaults.standard.bool(forKey: enabledKey) {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: Self.enabledKey)
            if isEnabled {
                requestPermissions()
                start()
            } else {
                stop()
            }
        }
    }
    private(set) var needsPermission = false

    @ObservationIgnored private var dockObserver: AXObserver?
    @ObservationIgnored private var dockList: AXUIElement?
    @ObservationIgnored private var dockProcessID: pid_t = 0
    @ObservationIgnored private var appsObserver: AnyCancellable?

    @ObservationIgnored private var updateTask: Task<Void, Never>?
    @ObservationIgnored private var shownApp: NSRunningApplication?
    @ObservationIgnored private let panel: NSPanel

    init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.backgroundColor = .clear
        panel.isOpaque = false
        // Por encima del Dock (tapa la etiqueta con el nombre) pero por debajo de sus menús.
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]

        // Al abrir o cerrar cualquier app se comprueba si el Dock se ha reiniciado.
        // También sirve para empezar cuando se cierra Ajustes después de dar el permiso.
        appsObserver = NSWorkspace.shared.publisher(for: \.runningApplications)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.start()
            }
    }

    /// Empieza a escuchar al Dock. Si ya lo está haciendo, o falta el permiso, no hace nada.
    func start() {
        guard isEnabled else { return }
        needsPermission = !AXIsProcessTrusted() || !CGPreflightScreenCaptureAccess()

        guard AXIsProcessTrusted(),
              let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first,
              dock.processIdentifier != dockProcessID else { return }
        stop()

        // Los iconos están dentro del único elemento de tipo lista del Dock.
        let dockElement = AXUIElementCreateApplication(dock.processIdentifier)
        let children = DockWindowReader.attribute(kAXChildrenAttribute, of: dockElement) as? [AXUIElement] ?? []
        guard let list = children.first(where: { DockWindowReader.attribute(kAXRoleAttribute, of: $0) as? String == kAXListRole }) else { return }

        // Es una función de C: no puede usar self, así que lo recibe como puntero en el último parámetro.
        let callback: AXObserverCallback = { _, _, _, pointer in
            guard let pointer else { return }
            let controller = Unmanaged<DockPreviewController>.fromOpaque(pointer).takeUnretainedValue()
            MainActor.assumeIsolated { controller.scheduleUpdate() }
        }
        var observer: AXObserver?
        AXObserverCreate(dock.processIdentifier, callback, &observer)
        guard let observer else { return }

        let pointer = Unmanaged.passUnretained(self).toOpaque()
        AXObserverAddNotification(observer, list, kAXSelectedChildrenChangedNotification as CFString, pointer)
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        dockObserver = observer
        dockList = list
        dockProcessID = dock.processIdentifier
    }

    private func stop() {
        if let dockObserver {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(dockObserver), .commonModes)
        }
        dockObserver = nil
        dockList = nil
        dockProcessID = 0
        updateTask?.cancel()
        hide()
    }

    private func requestPermissions() {
        // La clave es el texto de kAXTrustedCheckOptionPrompt: hace que macOS muestre su aviso.
        AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        CGRequestScreenCaptureAccess()
    }

    /// Espera un poco antes de actualizar: así no se captura nada al cruzar el Dock deprisa y da tiempo
    /// a llevar el cursor del icono a la vista previa.
    private func scheduleUpdate() {
        updateTask?.cancel()
        updateTask = Task {
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            await update()
            // El Dock a veces tarda en enterarse de que el cursor ha salido, y no avisa al salir
            // de la vista previa. Por eso se repite la comprobación hasta que se cierra.
            if !Task.isCancelled && panel.isVisible {
                scheduleUpdate()
            }
        }
    }

    /// Enseña las ventanas del icono señalado. Si no hay ninguno, esconde la vista previa
    /// salvo que el cursor esté encima de ella.
    private func update() async {
        guard let icon = selectedIcon() else {
            if !panel.frame.contains(NSEvent.mouseLocation) {
                hide()
            }
            return
        }
        guard let app = runningApp(of: icon) else {
            hide()
            return
        }
        if app == shownApp { return }

        let windows = await DockWindowReader.readWindows(of: app)
        guard !Task.isCancelled else { return }
        if windows.isEmpty {
            hide()
        } else {
            show(windows, of: app, icon: icon)
        }
    }

    private func selectedIcon() -> AXUIElement? {
        guard let dockList else { return nil }
        let selected = DockWindowReader.attribute(kAXSelectedChildrenAttribute, of: dockList) as? [AXUIElement]
        return selected?.first
    }

    /// App abierta a la que pertenece el icono, o nil si está cerrada o es una carpeta o la papelera.
    private func runningApp(of icon: AXUIElement) -> NSRunningApplication? {
        guard let url = DockWindowReader.attribute(kAXURLAttribute, of: icon) as? URL else { return nil }
        return NSWorkspace.shared.runningApplications.first { $0.bundleURL?.path == url.path }
    }

    private func show(_ windows: [DockWindow], of app: NSRunningApplication, icon: AXUIElement) {
        guard let iconFrame = frame(of: icon),
              let screen = NSScreen.screens.first(where: { $0.frame.intersects(iconFrame) }) else { return }

        let view = DockPreviewView(app: app, windows: windows, maxWidth: screen.frame.width - 40) { [weak self] window in
            DockWindowReader.focus(window, of: app)
            self?.hide()
        }
        let hostingView = NSHostingView(rootView: view)
        let size = hostingView.fittingSize
        let origin = Self.panelOrigin(icon: iconFrame, panelSize: size, screen: screen.frame, isDockVertical: isDockVertical())

        panel.contentView = hostingView
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        panel.orderFrontRegardless()
        shownApp = app
    }

    private func hide() {
        panel.orderOut(nil)
        // Se quita la vista para liberar las capturas.
        panel.contentView = nil
        shownApp = nil
    }

    /// El Dock está a un lado de la pantalla si su lista de iconos es más alta que ancha.
    private func isDockVertical() -> Bool {
        guard let dockList, let listFrame = frame(of: dockList) else { return false }
        return listFrame.height > listFrame.width
    }

    /// Posición de un elemento en coordenadas de AppKit. Accesibilidad mide desde arriba
    /// de la pantalla principal y AppKit desde abajo, por eso se le da la vuelta a la y.
    private func frame(of element: AXUIElement) -> CGRect? {
        guard let value = DockWindowReader.attribute("AXFrame", of: element) else { return nil }
        var frame = CGRect.zero
        AXValueGetValue(value as! AXValue, .cgRect, &frame)
        frame.origin.y = (NSScreen.screens.first?.frame.height ?? 0) - frame.maxY
        return frame
    }

    /// Fórmula pura: esquina inferior izquierda de la vista previa para que quede centrada junto al icono
    /// (encima si el Dock está abajo, al lado si es vertical) sin salirse de la pantalla.
    static func panelOrigin(icon: CGRect, panelSize: CGSize, screen: CGRect, isDockVertical: Bool) -> CGPoint {
        let margin: CGFloat = 8
        var x = icon.midX - panelSize.width / 2
        var y = icon.maxY + margin

        if isDockVertical {
            let isOnLeft = icon.midX < screen.midX
            x = isOnLeft ? icon.maxX + margin : icon.minX - margin - panelSize.width
            y = icon.midY - panelSize.height / 2
        }

        x = min(max(x, screen.minX + margin), screen.maxX - margin - panelSize.width)
        y = min(max(y, screen.minY + margin), screen.maxY - margin - panelSize.height)
        return CGPoint(x: x, y: y)
    }
}
