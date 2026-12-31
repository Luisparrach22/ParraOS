import AppKit
import Observation

/// Coloca ventanas de cualquier app en la pantalla. Necesita el permiso de Accesibilidad.
@MainActor
@Observable
final class WindowManager {
    /// Coloca la ventana que se está usando.
    func moveActive(to position: WindowPosition) {
        guard Accessibility.request(), let window = AppWindow.active(), let frame = window.frame,
              let area = Self.area(for: frame) else { return }
        window.move(to: position.frame(for: frame, in: area))
    }

    /// Lleva la ventana que se está usando al sitio de otra ya colocada. Cada pulsación pasa al siguiente sitio.
    func matchPlaced() {
        guard Accessibility.request(), let window = AppWindow.active(), let frame = window.frame,
              let area = Self.area(for: frame) else { return }
        let places = WindowSpace.placed(in: area, windows: WindowInfo.visible().map(\.frame))
        guard !places.isEmpty else { return }

        let current = places.firstIndex { $0.isClose(to: frame, margin: 10) }
        window.move(to: places[current.map { ($0 + 1) % places.count } ?? 0])
    }

    /// Parte libre, sin el Dock ni la barra de menú, de la pantalla donde está la mayor parte de la ventana.
    static func area(for frame: CGRect) -> CGRect? {
        let screen = NSScreen.screens.max { overlap($0.frame, frame) < overlap($1.frame, frame) }
        return screen?.visibleFrame
    }

    private static func overlap(_ screen: CGRect, _ window: CGRect) -> CGFloat {
        let common = screen.intersection(window)
        return common.width * common.height
    }
}
