import SwiftUI
import Combine
import DynamicNotchKit

/// Controla el notch al estilo de la Dynamic Island del iPhone:
/// - Recogido (compacto) sobre el notch. Si suena música, muestra la carátula y las barras a los lados.
/// - Al pasar el cursor se despliega con la música y las métricas, y al quitarlo se vuelve a recoger.
/// Hay un notch en cada pantalla. En las que no tienen notch (monitores externos) no se ve nada:
/// una zona invisible en el centro de la parte de arriba lo despliega al pasar el cursor.
/// Es @MainActor porque DynamicNotch solo se puede usar desde el hilo principal.
@MainActor
final class NotchController {
    private typealias Notch = DynamicNotch<NotchView, CompactArtworkView, CompactBarsView>

    private let monitor: SystemMonitor
    private let pomodoro: PomodoroTimer
    // Cada DynamicNotch dibuja una sola ventana, así que se crea uno por pantalla (la clave es su número).
    // Los de pantallas desconectadas se guardan para reutilizarlos, porque la librería nunca los libera.
    private var notches: [CGDirectDisplayID: Notch] = [:]
    private var hoverObservers: [AnyCancellable] = []
    // Zonas invisibles de las pantallas sin notch.
    private var hotZones: [NSPanel] = []
    private var screenObserver: AnyCancellable?

    init(monitor: SystemMonitor, pomodoro: PomodoroTimer) {
        self.monitor = monitor
        self.pomodoro = pomodoro
        showOnAllScreens()

        // Al conectar o desconectar un monitor el aviso llega varias veces seguidas:
        // se espera 1 s desde el último y se atiende una sola vez.
        screenObserver = NotificationCenter.default
            .publisher(for: NSApplication.didChangeScreenParametersNotification)
            .debounce(for: .seconds(1), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.screensChanged()
            }
    }

    /// Coloca el notch recogido en las pantallas con notch (mientras está visible es cuando detecta
    /// el cursor) y una zona invisible en las que no lo tienen.
    private func showOnAllScreens() {
        for screen in NSScreen.screens {
            let notch = notch(for: screen)
            if screen.safeAreaInsets.top > 0 {
                Task { await notch.compact(on: screen) }
            } else {
                addHotZone(on: screen, notch: notch)
            }
        }
    }

    /// Crea una ventana transparente del tamaño de un notch en el centro de la barra de menú.
    /// Al entrar el cursor despliega el notch de esa pantalla.
    private func addHotZone(on screen: NSScreen, notch: Notch) {
        let width: CGFloat = 300
        // Alto de la barra de menú. Si está oculta sale 0, así que se usa un mínimo de 24 pt.
        let height = max(screen.frame.maxY - screen.visibleFrame.maxY, 24)
        let frame = NSRect(x: screen.frame.midX - width / 2, y: screen.frame.maxY - height, width: width, height: height)

        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.backgroundColor = .clear
        // Por defecto el ratón atraviesa las partes transparentes; así la ventana sí lo detecta.
        panel.ignoresMouseEvents = false
        // Por encima de la barra de menú y visible en todos los escritorios, también en apps a pantalla completa.
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        panel.contentView = NSHostingView(rootView: Color.clear
            .contentShape(Rectangle())
            .onHover { isHovering in
                if isHovering {
                    Task { await notch.expand(on: screen) }
                }
            })
        panel.orderFrontRegardless()
        hotZones.append(panel)
    }

    /// Devuelve el notch de una pantalla y lo crea la primera vez.
    private func notch(for screen: NSScreen) -> Notch {
        let screenID = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID ?? 0
        if let notch = notches[screenID] {
            return notch
        }

        // Estilo .notch también en pantallas sin notch; con .auto la librería no tendría estado recogido en ellas.
        // Copias locales para que los bloques de las vistas no capturen self.
        let monitor = monitor
        let pomodoro = pomodoro
        let notch = Notch(style: .notch) {
            NotchView(monitor: monitor, pomodoro: pomodoro)
        } compactLeading: {
            CompactArtworkView(monitor: monitor, pomodoro: pomodoro)
        } compactTrailing: {
            CompactBarsView(monitor: monitor, pomodoro: pomodoro)
        }
        // Pasa directamente de recogido a desplegado, sin esconderse entre medias.
        notch.transitionConfiguration.skipIntermediateHides = true

        // isHovering es @Published en la librería: cada vez que cambia se ejecuta este bloque.
        let observer = notch.$isHovering
            .removeDuplicates()
            .sink { [weak self] isHovering in
                self?.hoverChanged(notch, isHovering: isHovering)
            }
        hoverObservers.append(observer)

        notches[screenID] = notch
        return notch
    }

    /// Despliega el notch al entrar el cursor y al salir lo recoge (o lo esconde si la pantalla no tiene notch).
    private func hoverChanged(_ notch: Notch, isHovering: Bool) {
        guard let screen = notch.windowController?.window?.screen else { return }
        Task {
            if isHovering {
                await notch.expand(on: screen)
            } else if screen.safeAreaInsets.top > 0 {
                await notch.compact(on: screen)
            } else {
                await notch.hide()
            }
        }
    }

    /// Al conectar o desconectar un monitor, la librería mueve las ventanas de todos los notch
    /// a la primera pantalla. Por eso se quitan todos y se vuelve a poner uno en cada pantalla.
    private func screensChanged() {
        for panel in hotZones {
            panel.orderOut(nil)
        }
        hotZones.removeAll()

        Task {
            for notch in notches.values {
                await notch.hide()
                // Si el notch ya estaba escondido, hide() no hace nada, pero la librería
                // puede haberle abierto una ventana nueva al cambiar las pantallas.
                notch.windowController?.close()
                notch.windowController = nil
            }
            showOnAllScreens()
        }
    }
}
