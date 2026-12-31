import AppKit
import Observation
import SwiftUI

/// Coloca la ventana que se arrastra con el ratón al llevarla a un borde o a una esquina.
/// Con ⌘ la encaja en el hueco libre, o cambia a la vez el tamaño de dos ventanas pegadas.
/// macOS solo avisa mientras se arrastra algo, así que con el ratón quieto no gasta nada.
@MainActor
@Observable
final class WindowDragger {
    static let disabledKey = "windowDragDisabled"
    static let needsShiftKey = "windowDragNeedsShift"

    var isEnabled = !UserDefaults.standard.bool(forKey: disabledKey) {
        didSet {
            UserDefaults.standard.set(!isEnabled, forKey: Self.disabledKey)
            updateMonitor()
        }
    }
    /// Normalmente Mayús evita que se coloque. Con esta opción es al revés: solo se coloca con Mayús.
    var needsShift = UserDefaults.standard.bool(forKey: needsShiftKey) {
        didSet { UserDefaults.standard.set(needsShift, forKey: Self.needsShiftKey) }
    }

    @ObservationIgnored private let windowManager: WindowManager
    @ObservationIgnored private var monitor: Any?
    @ObservationIgnored private lazy var preview = makePreview()

    // Datos del arrastre actual.
    @ObservationIgnored private var isDragging = false
    /// Las ventanas como estaban al empezar, de delante a atrás. Solo cambia la arrastrada, así que se leen una vez.
    @ObservationIgnored private var windows: [WindowInfo] = []
    /// Las que había bajo el cursor. En el borde entre dos ventanas pegadas no se sabe cuál es hasta que cambia.
    @ObservationIgnored private var candidates: [WindowInfo] = []
    /// La ventana que se está arrastrando o cambiando de tamaño.
    @ObservationIgnored private var window: WindowInfo?
    /// Ventanas pegadas a la que se está cambiando de tamaño.
    @ObservationIgnored private var neighbors: [Neighbor]?
    @ObservationIgnored private var lastResizeDate = Date.distantPast
    /// Sitio donde se colocará al soltar.
    @ObservationIgnored private var target: CGRect?

    init(windowManager: WindowManager) {
        self.windowManager = windowManager
        updateMonitor()
    }

    private func updateMonitor() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
        guard isEnabled else { return }
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDragged, .leftMouseUp]) { [weak self] event in
            if event.type == .leftMouseUp {
                self?.mouseReleased()
            } else {
                self?.mouseDragged(to: NSEvent.mouseLocation, modifiers: event.modifierFlags)
            }
        }
    }

    private func mouseDragged(to point: CGPoint, modifiers: NSEvent.ModifierFlags) {
        if !isDragging {
            isDragging = true
            // Sin el permiso no se podría mover: se ignora en vez de pedirlo en cada arrastre.
            windows = AXIsProcessTrusted() ? WindowInfo.visible() : []
            // Con un margen, porque el tamaño también se cambia desde justo fuera de la ventana.
            candidates = windows.filter { $0.frame.insetBy(dx: -5, dy: -5).contains(point) }
        }

        // Se mira si la ventana ha cambiado solo cuando hace falta: la mayoría de arrastres son para
        // seleccionar texto o mover archivos.
        let usesCommand = modifiers.contains(.command)
        let edgeTarget = modifiers.contains(.shift) == needsShift ? edgeFrame(at: point) : nil
        guard usesCommand || edgeTarget != nil, let (window, frame) = changedWindow() else {
            show(nil)
            return
        }

        if frame.size == window.frame.size {
            show(usesCommand ? freeSpace(at: point) : edgeTarget)
        } else {
            show(nil)
            if usesCommand {
                resizeNeighbors(of: window, to: frame)
            }
        }
    }

    /// La ventana que ha cambiado desde que empezó el arrastre y su marco actual, o nil si no ha cambiado ninguna.
    private func changedWindow() -> (WindowInfo, CGRect)? {
        for candidate in window.map({ [$0] }) ?? candidates {
            if let frame = candidate.currentFrame(), frame != candidate.frame {
                window = candidate
                return (candidate, frame)
            }
        }
        return nil
    }

    private func mouseReleased() {
        if let window, let neighbors, !neighbors.isEmpty, let frame = window.currentFrame() {
            finishResizing(window, frame: frame, neighbors: neighbors)
        }
        if let window, let target, let frame = window.currentFrame(), let area = Self.screen(at: NSEvent.mouseLocation)?.visibleFrame {
            // Se espera a que la app termine su propio arrastre: si no, la volvería a dejar donde estaba.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [windowManager] in
                if let window = AppWindow(WindowInfo(id: window.id, pid: window.pid, frame: frame)) {
                    windowManager.place(window, at: target, area: area)
                }
            }
        }
        show(nil)
        isDragging = false
        window = nil
        windows = []
        candidates = []
        neighbors = nil
    }

    /// Sitio que corresponde al borde donde está el cursor, o nil si no está en ninguno.
    private func edgeFrame(at point: CGPoint) -> CGRect? {
        guard let screen = Self.screen(at: point) else { return nil }
        return windowManager.dragFrame(at: point, screen: screen.frame, area: screen.visibleFrame)
    }

    private static func screen(at point: CGPoint) -> NSScreen? {
        NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) }
    }

    private func freeSpace(at point: CGPoint) -> CGRect? {
        guard let area = Self.screen(at: point)?.visibleFrame else { return nil }
        let frames = windows.filter { $0.id != window?.id }.map(\.frame).filter { $0.intersects(area) }
        return WindowSpace.free(at: point, in: area, windows: frames)
    }

    // MARK: - Dos ventanas a la vez

    /// Ventana pegada a la que se arrastra, y su lado que no se mueve.
    private struct Neighbor {
        let window: AppWindow
        let frame: CGRect
        let isOnTheRight: Bool

        /// Marco para que siga pegada cuando la otra acaba en esa posición.
        func frame(touching x: CGFloat) -> CGRect {
            let minX = isOnTheRight ? x : frame.minX
            let maxX = isOnTheRight ? frame.maxX : x
            return CGRect(x: minX, y: frame.minY, width: max(maxX - minX, 0), height: frame.height)
        }
    }

    private func resizeNeighbors(of window: WindowInfo, to frame: CGRect) {
        // Como mucho 30 veces por segundo: el ratón avisa más a menudo y cada cambio obliga a la otra app a redibujarse.
        guard Date().timeIntervalSince(lastResizeDate) >= 1.0 / 30 else { return }
        lastResizeDate = Date()

        // Se buscan una sola vez, con las posiciones que tenían al empezar.
        let neighbors = neighbors ?? windows.filter { $0.id != window.id }.compactMap { other in
            let isOnTheRight = WindowSpace.areSideBySide(window.frame, other.frame)
            guard isOnTheRight || WindowSpace.areSideBySide(other.frame, window.frame) else { return nil }
            return AppWindow(other).map { Neighbor(window: $0, frame: other.frame, isOnTheRight: isOnTheRight) }
        }
        self.neighbors = neighbors

        for neighbor in neighbors {
            neighbor.window.move(to: neighbor.frame(touching: neighbor.isOnTheRight ? frame.maxX : frame.minX))
        }
    }

    /// Si una vecina no ha podido encoger tanto, por su tamaño mínimo, se ajusta la arrastrada para que no se tapen.
    private func finishResizing(_ window: WindowInfo, frame: CGRect, neighbors: [Neighbor]) {
        var minX = frame.minX
        var maxX = frame.maxX
        for neighbor in neighbors {
            guard let size = neighbor.window.frame?.size else { continue }
            if neighbor.isOnTheRight {
                maxX = min(maxX, neighbor.frame.maxX - size.width)
                neighbor.window.move(to: neighbor.frame(touching: maxX))
            } else {
                minX = max(minX, neighbor.frame.minX + size.width)
                neighbor.window.move(to: neighbor.frame(touching: minX))
            }
        }
        guard minX != frame.minX || maxX != frame.maxX else { return }
        AppWindow(WindowInfo(id: window.id, pid: window.pid, frame: frame))?
            .move(to: CGRect(x: minX, y: frame.minY, width: maxX - minX, height: frame.height))
    }

    // MARK: - Vista previa

    private func show(_ frame: CGRect?) {
        guard frame != target else { return }
        target = frame
        if let frame {
            preview.setFrame(frame, display: true)
            preview.orderFrontRegardless()
        } else {
            preview.orderOut(nil)
        }
    }

    private func makePreview() -> FloatingPanel {
        let panel = FloatingPanel()
        panel.ignoresMouseEvents = true
        let shape = RoundedRectangle(cornerRadius: 12)
        panel.contentView = NSHostingView(rootView: shape
            .fill(Color.accentColor.opacity(0.25))
            .overlay { shape.strokeBorder(Color.accentColor, lineWidth: 2) }
            .padding(6))
        return panel
    }
}
