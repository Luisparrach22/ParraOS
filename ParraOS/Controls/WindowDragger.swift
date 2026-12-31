import AppKit
import Observation
import SwiftUI

/// Coloca la ventana que se arrastra con el ratón al llevarla a un borde o a una esquina.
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

    @ObservationIgnored private var monitor: Any?
    @ObservationIgnored private lazy var preview = makePreview()

    // Datos del arrastre actual.
    @ObservationIgnored private var isDragging = false
    /// Ventana que hay bajo el cursor, como estaba al empezar.
    @ObservationIgnored private var window: WindowInfo?
    /// Sitio donde se colocará al soltar.
    @ObservationIgnored private var target: CGRect?

    init() {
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
            window = AXIsProcessTrusted() ? WindowInfo.visible().first { $0.frame.contains(point) } : nil
        }

        // Se mira si la ventana se mueve solo cuando el cursor está en un borde: la mayoría de arrastres
        // son para seleccionar texto o mover archivos.
        let edgeTarget = modifiers.contains(.shift) == needsShift ? Self.target(at: point) : nil
        guard let window, let edgeTarget, let frame = window.currentFrame() else {
            show(nil)
            return
        }
        let isMoving = frame.size == window.frame.size && frame.origin != window.frame.origin
        show(isMoving ? edgeTarget : nil)
    }

    private func mouseReleased() {
        if let window, let target, let frame = window.currentFrame() {
            // Se espera a que la app termine su propio arrastre: si no, la volvería a dejar donde estaba.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                AppWindow(WindowInfo(id: window.id, pid: window.pid, frame: frame))?.move(to: target)
            }
        }
        show(nil)
        isDragging = false
        window = nil
    }

    /// Sitio que corresponde al borde donde está el cursor, o nil si no está en ninguno.
    private static func target(at point: CGPoint) -> CGRect? {
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(point, $0.frame, false) }) else { return nil }
        return ScreenEdges(at: point, in: screen.frame).position?.frame(for: .zero, in: screen.visibleFrame)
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
