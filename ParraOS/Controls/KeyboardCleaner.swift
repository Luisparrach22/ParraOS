import AppKit
import Observation
import SwiftUI

/// Bloquea el teclado para poder limpiarlo, con un aviso en pantalla para salir con el ratón.
/// El botón de encendido no se puede bloquear.
@MainActor
@Observable
final class KeyboardCleaner {
    /// Por seguridad, el teclado vuelve solo cuando pasa este tiempo.
    static let duration = 120

    private(set) var secondsLeft = 0
    @ObservationIgnored private var tap: CFMachPort?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private let panel = FloatingPanel()

    var isActive: Bool { secondsLeft > 0 }

    func start() {
        guard !isActive, Accessibility.request(), blockKeyboard() else { return }
        secondsLeft = Self.duration
        showPanel()

        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        secondsLeft = 0
        if let tap {
            // Al invalidarlo deja de recibir teclas y macOS lo quita.
            CFMachPortInvalidate(tap)
        }
        tap = nil
        panel.orderOut(nil)
        panel.contentView = nil
    }

    private func tick() {
        secondsLeft -= 1
        if secondsLeft == 0 {
            stop()
        }
    }

    private func showPanel() {
        guard let screen = NSScreen.main else { return }
        let view = NSHostingView(rootView: KeyboardCleaningView(cleaner: self))
        let size = view.fittingSize
        let origin = NSPoint(x: screen.frame.midX - size.width / 2, y: screen.frame.midY - size.height / 2)
        panel.contentView = view
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        panel.makeKeyAndOrderFront(nil)
    }

    /// Pide a macOS que pase por aquí todas las teclas antes de repartirlas, y las descarta.
    private func blockKeyboard() -> Bool {
        // Las teclas de brillo, volumen y música llegan como "systemDefined".
        let types: [NSEvent.EventType] = [.keyDown, .keyUp, .flagsChanged, .systemDefined]
        let mask = types.reduce(CGEventMask(0)) { $0 | 1 << CGEventMask($1.rawValue) }

        // macOS avisa con una función de C, que no puede usar self: se le pasa como puntero.
        let pointer = Unmanaged.passUnretained(self).toOpaque()
        tap = CGEvent.tapCreate(tap: .cghidEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask, callback: { _, type, event, pointer in
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                // macOS lo apaga si el Mac va muy lento: se vuelve a encender.
                guard let pointer else { return nil }
                let cleaner = Unmanaged<KeyboardCleaner>.fromOpaque(pointer).takeUnretainedValue()
                MainActor.assumeIsolated {
                    if let tap = cleaner.tap {
                        CGEvent.tapEnable(tap: tap, enable: true)
                    }
                }
                return nil
            }
            return KeyboardCleaner.isKeyboard(event) ? nil : Unmanaged.passUnretained(event)
        }, userInfo: pointer)

        guard let tap else { return false }
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        return true
    }

    /// Los avisos "systemDefined" no son solo del teclado: los de las teclas especiales tienen el subtipo 8.
    nonisolated static func isKeyboard(_ event: CGEvent) -> Bool {
        guard event.type.rawValue == NSEvent.EventType.systemDefined.rawValue else { return true }
        return NSEvent(cgEvent: event)?.subtype.rawValue == 8
    }
}
