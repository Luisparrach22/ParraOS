import AppKit
import Observation

/// Baja el brillo de los monitores externos por software, así que funciona con cualquiera.
/// Cambia la gamma de la pantalla en vez de poner una ventana oscura encima: no gasta nada mientras está aplicado.
/// Al cerrar la app, macOS restaura los colores solo.
@Observable
final class ScreenDimmer {
    /// Brillo mínimo, para que la pantalla nunca se quede negra.
    static let minimumBrightness = 0.2

    private(set) var externalScreens: [CGDirectDisplayID] = []
    /// Brillo de los monitores externos, de `minimumBrightness` a 1 (sin atenuar).
    var brightness = 1.0 {
        didSet { apply() }
    }

    init() {
        screensChanged()

        // Al conectar un monitor o despertar el Mac, macOS vuelve a poner los colores normales.
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            self?.screensChanged()
        }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.screensChanged()
        }
    }

    /// Sube o baja el brillo un 10 %, para los atajos de teclado.
    func changeBrightness(by amount: Double) {
        brightness = min(max(brightness + amount, Self.minimumBrightness), 1)
    }

    private func screensChanged() {
        externalScreens = NSScreen.screens
            .compactMap { $0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID }
            .filter { CGDisplayIsBuiltin($0) == 0 }

        if brightness < 1 {
            apply()
        }
    }

    private func apply() {
        guard brightness < 1 else {
            // Devuelve a todas las pantallas su perfil de color.
            CGDisplayRestoreColorSyncSettings()
            return
        }
        for screen in externalScreens {
            Self.setBrightness(brightness, of: screen)
        }
    }

    /// Limita el valor más alto de rojo, verde y azul que puede dar la pantalla.
    static func setBrightness(_ brightness: Double, of screen: CGDirectDisplayID) {
        let maximum = CGGammaValue(max(brightness, minimumBrightness))
        CGSetDisplayTransferByFormula(screen, 0, maximum, 1, 0, maximum, 1, 0, maximum, 1)
    }
}
