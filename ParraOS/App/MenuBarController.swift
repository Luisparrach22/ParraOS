import SwiftUI

/// Icono de la barra de menú. Con clic izquierdo abre el panel y con clic derecho el menú con Preferencias y Salir.
/// No se usa MenuBarExtra porque pone un fondo esmerilado que no se puede quitar y tapa el Liquid Glass:
/// aquí el panel es una ventana transparente con su propio fondo de cristal.
@MainActor
final class MenuBarController: NSObject, NSWindowDelegate {
    private let monitor: SystemMonitor
    private let pomodoro: PomodoroTimer
    private let controls: AppControls

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let panel = MenuBarPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
    private var closeDate = Date.distantPast
    // Se crea la primera vez que se abre y después se reutiliza.
    private lazy var preferencesWindow = makePreferencesWindow()

    init(monitor: SystemMonitor, pomodoro: PomodoroTimer, controls: AppControls) {
        self.monitor = monitor
        self.pomodoro = pomodoro
        self.controls = controls
        super.init()

        statusItem.button?.image = NSImage(named: "MenuBarIcon")
        statusItem.button?.toolTip = "ParraOS"
        statusItem.button?.imagePosition = .imageLeading
        // Todas las cifras del mismo ancho, para que el icono no se mueva cuando cambian.
        statusItem.button?.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        statusItem.button?.target = self
        statusItem.button?.action = #selector(iconClicked)
        // Por defecto el botón solo avisa del clic izquierdo.
        statusItem.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])

        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        panel.delegate = self

        updateTitle()
    }

    /// Escribe junto al icono las métricas elegidas. Solo se repite cuando cambia alguna.
    private func updateTitle() {
        let title = withObservationTracking {
            guard monitor.metricsEnabled, !monitor.menuBarMetrics.isEmpty else { return "" }
            let stats = monitor.stats
            return " " + monitor.menuBarMetrics.map { $0.text(stats) }.joined(separator: "  ")
        } onChange: { [weak self] in
            // Avisa justo antes del cambio: se espera a que el valor nuevo ya esté puesto.
            Task { @MainActor in self?.updateTitle() }
        }

        // Cambiar el texto obliga a redibujar la barra de menú, aunque sea el mismo.
        if statusItem.button?.title != title {
            statusItem.button?.title = title
        }
    }

    @objc private func iconClicked() {
        if NSApp.currentEvent?.type == .rightMouseDown {
            close()
            showMenu()
        } else if panel.isVisible {
            close()
        } else if Date().timeIntervalSince(closeDate) > 0.3 {
            // Al pulsar el icono con el panel abierto, el panel ya se ha cerrado solo justo antes
            // (windowDidResignKey): en ese caso no hay que volver a abrirlo.
            open()
        }
    }

    /// Abre o cierra el panel con el atajo de teclado.
    func togglePanel() {
        if panel.isVisible {
            close()
        } else {
            open()
        }
    }

    private func open() {
        guard let icon = statusItem.button?.window, let screen = icon.screen else { return }

        // La vista se crea al abrir y se quita al cerrar, para que las métricas solo se lean mientras se ven.
        let view = MenuBarView(monitor: monitor, pomodoro: pomodoro, controls: controls)
            .onGeometryChange(for: CGFloat.self) { geometry in
                geometry.size.height
            } action: { [weak self] height in
                // Se espera a que termine de dibujarse: cambiar la ventana a mitad cierra la app.
                DispatchQueue.main.async {
                    self?.changeHeight(to: height)
                }
            }
        let hostingView = NSHostingView(rootView: view)
        let size = hostingView.fittingSize
        // Sin esto SwiftUI también cambiaría el tamaño de la ventana por su cuenta.
        hostingView.sizingOptions = []

        // Centrado debajo del icono, sin salirse por la derecha de la pantalla.
        let x = min(icon.frame.midX - size.width / 2, screen.frame.maxX - size.width - 8)
        panel.contentView = hostingView
        panel.setFrame(NSRect(x: x, y: icon.frame.minY - 4 - size.height, width: size.width, height: size.height), display: true)
        panel.makeKeyAndOrderFront(nil)
    }

    /// Adapta la ventana al contenido, por ejemplo al copiar un texto, sin mover el borde de arriba.
    private func changeHeight(to height: CGFloat) {
        var frame = panel.frame
        frame.origin.y = frame.maxY - height
        frame.size.height = height
        panel.setFrame(frame, display: true)
    }

    private func close() {
        guard panel.isVisible else { return }
        closeDate = Date()
        panel.orderOut(nil)
        panel.contentView = nil
    }

    /// Se ha pulsado fuera del panel.
    func windowDidResignKey(_ notification: Notification) {
        close()
    }

    private func showMenu() {
        guard let button = statusItem.button else { return }
        let menu = NSMenu()
        menu.addItem(withTitle: "Preferencias…", action: #selector(openPreferences), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Salir de ParraOS", action: #selector(NSApplication.terminate), keyEquivalent: "")
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 6), in: button)
    }

    @objc private func openPreferences() {
        // La app no sale en el Dock: hay que activarla para que la ventana quede delante de las demás.
        NSApp.activate()
        preferencesWindow.makeKeyAndOrderFront(nil)
    }

    private func makePreferencesWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: PreferencesView(monitor: monitor, pomodoro: pomodoro, controls: controls)))
        window.title = "Preferencias de ParraOS"
        window.styleMask = [.titled, .closable]
        // Al cerrarla solo se oculta, para poder abrirla otra vez.
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }
}

/// Una ventana sin bordes no recibe el foco por defecto, y sin él no se sabría cuándo se pulsa fuera.
private final class MenuBarPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}
