import SwiftUI
import DynamicNotchKit

/// Muestra y oculta el panel del notch con DynamicNotchKit.
/// Con el estilo `.auto` la librería dibuja el panel en el notch y, si la pantalla no tiene notch,
/// lo muestra como ventana flotante.
/// Es @MainActor porque DynamicNotch solo se puede usar desde el hilo principal.
@MainActor
@Observable
final class NotchController {
    private(set) var isVisible = false

    // Se crea un solo DynamicNotch y se reutiliza: la librería lo mantiene vivo internamente,
    // así que crear uno nuevo cada vez dejaría los anteriores en memoria.
    @ObservationIgnored private let notch: DynamicNotch<NotchView, EmptyView, EmptyView>

    init(monitor: SystemMonitor) {
        notch = DynamicNotch(style: .auto) {
            NotchView(monitor: monitor)
        }
    }

    /// Muestra el panel si está oculto y lo oculta si está visible. Se queda abierto hasta ocultarlo.
    func toggle() {
        isVisible.toggle()
        if isVisible {
            Task { await notch.expand() }
        } else {
            Task { await notch.hide() }
        }
    }
}
