import AppKit
import Observation

/// Coloca ventanas de cualquier app en la pantalla. Necesita el permiso de Accesibilidad.
@MainActor
@Observable
final class WindowManager {
    static let zonesKey = "windowZones"
    static let suggestionsDisabledKey = "windowSuggestionsDisabled"

    /// Zonas definidas por el usuario.
    var zones: [WindowZone] {
        didSet {
            UserDefaults.standard.set(try? JSONEncoder().encode(zones), forKey: Self.zonesKey)
            shortcuts.zoneShortcuts = zones.compactMap(\.shortcut)
        }
    }

    /// Al colocar una ventana a un lado, propone las demás para el otro.
    var suggestsWindows = !UserDefaults.standard.bool(forKey: suggestionsDisabledKey) {
        didSet { UserDefaults.standard.set(!suggestsWindows, forKey: Self.suggestionsDisabledKey) }
    }
    /// Enseña las ventanas que pueden ir en el hueco. Recibe el hueco y el marco de la ventana colocada.
    /// Lo rellena ParraOSApp al arrancar.
    @ObservationIgnored var suggest: ((CGRect, CGRect) -> Void)?

    @ObservationIgnored private let shortcuts: GlobalShortcuts
    /// Última zona puesta con un atajo, para pasar a la siguiente si se repite.
    @ObservationIgnored private var lastCycle: (shortcut: Shortcut, index: Int, frame: CGRect)?

    init(shortcuts: GlobalShortcuts) {
        self.shortcuts = shortcuts
        let data = UserDefaults.standard.data(forKey: Self.zonesKey) ?? Data()
        zones = (try? JSONDecoder().decode([WindowZone].self, from: data)) ?? []

        shortcuts.zoneShortcuts = zones.compactMap(\.shortcut)
        shortcuts.zoneHandler = { [weak self] in self?.moveActive(toZonesOf: $0) }
    }

    /// Coloca la ventana que se está usando.
    func moveActive(to position: WindowPosition) {
        guard let (window, frame, screen) = activeWindow() else { return }
        place(window, at: position.frame(for: frame, in: screen.visibleFrame), area: screen.visibleFrame)
    }

    /// Mueve la ventana y, si queda un hueco al lado, propone otra para él. Devuelve cómo ha quedado,
    /// porque la ventana puede tener un tamaño mínimo.
    @discardableResult
    func place(_ window: AppWindow, at frame: CGRect, area: CGRect) -> CGRect {
        window.move(to: frame)
        let newFrame = window.frame ?? frame
        if suggestsWindows, let space = WindowSpace.rest(of: newFrame, in: area) {
            suggest?(space, newFrame)
        }
        return newFrame
    }

    /// Coloca la ventana en la zona de ese atajo. Si lo comparten varias, cada pulsación pasa a la siguiente.
    private func moveActive(toZonesOf shortcut: Shortcut) {
        guard let (window, frame, screen) = activeWindow() else { return }
        let frames = frames(for: shortcut, window: frame, screen: screen.frame.size, area: screen.visibleFrame)
        guard !frames.isEmpty else { return }

        // Solo se sigue la vuelta si la ventana está donde la dejó la pulsación anterior.
        var index = 0
        if let lastCycle, lastCycle.shortcut == shortcut, lastCycle.frame.isClose(to: frame) {
            index = (lastCycle.index + 1) % frames.count
        }
        let newFrame = place(window, at: frames[index], area: screen.visibleFrame)
        lastCycle = (shortcut, index, newFrame)
    }

    /// Sitios que comparten el atajo en esa pantalla: el de la acción de ventanas que lo tenga y los de las zonas.
    func frames(for shortcut: Shortcut, window: CGRect, screen: CGSize, area: CGRect) -> [CGRect] {
        let position = shortcuts.shortcuts.first { $0.value == shortcut }?.key.windowPosition
        let zones = zones.filter { $0.shortcut == shortcut && $0.screens.includes(screen) }
        return [position?.frame(for: window, in: area)].compactMap { $0 } + zones.map { $0.frame(in: area) }
    }

    /// Lleva la ventana que se está usando al sitio de otra ya colocada. Cada pulsación pasa al siguiente sitio.
    func matchPlaced() {
        guard let (window, frame, screen) = activeWindow() else { return }
        let places = WindowSpace.placed(in: screen.visibleFrame, windows: WindowInfo.visible().map(\.frame))
        guard !places.isEmpty else { return }

        let current = places.firstIndex { $0.isClose(to: frame, margin: 10) }
        window.move(to: places[current.map { ($0 + 1) % places.count } ?? 0])
    }

    /// Sitio donde se coloca una ventana arrastrada hasta ese punto, o nil si no está en un borde.
    /// Las zonas del usuario tienen prioridad sobre las mitades y los cuartos.
    func dragFrame(at point: CGPoint, screen: CGRect, area: CGRect) -> CGRect? {
        let edges = ScreenEdges(at: point, in: screen)
        guard let position = edges.position else { return nil }

        let zone = zones.filter { zone in
            guard zone.screens.includes(screen.size) else { return false }
            if edges.isCorner {
                return zone.edges == edges
            }
            // La zona tiene que tocar ese borde a la altura del cursor. Las de las esquinas solo salen en su esquina.
            return zone.edges.isSuperset(of: edges) && !zone.edges.isCorner
                && zone.frame(in: screen).insetBy(dx: -5, dy: -5).contains(point)
        }.min { $0.width * $0.height < $1.width * $1.height }

        return zone?.frame(in: area) ?? position.frame(for: .zero, in: area)
    }

    /// La ventana que se está usando, su marco y la pantalla donde está la mayor parte de ella.
    private func activeWindow() -> (AppWindow, CGRect, NSScreen)? {
        guard Accessibility.request(), let window = AppWindow.active(), let frame = window.frame else { return nil }
        let screen = NSScreen.screens.max { overlap($0.frame, frame) < overlap($1.frame, frame) }
        return screen.map { (window, frame, $0) }
    }

    private func overlap(_ screen: CGRect, _ window: CGRect) -> CGFloat {
        let common = screen.intersection(window)
        return common.width * common.height
    }
}
