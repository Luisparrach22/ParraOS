import SwiftUI
import Combine
import DynamicNotchKit

/// Controla el notch al estilo de la Dynamic Island del iPhone:
/// - Recogido (compacto) sobre el notch. Si suena música, muestra la carátula y las barras a los lados.
/// - Al pasar el cursor se despliega con la música y las métricas, y al quitarlo se vuelve a recoger.
/// Solo se muestra en pantallas con notch, porque la librería no tiene estado compacto sin notch.
/// Es @MainActor porque DynamicNotch solo se puede usar desde el hilo principal.
@MainActor
final class NotchController {
    private let notch: DynamicNotch<NotchView, CompactArtworkView, CompactBarsView>
    private var hoverObserver: AnyCancellable?

    init(monitor: SystemMonitor) {
        notch = DynamicNotch(style: .notch) {
            NotchView(monitor: monitor)
        } compactLeading: {
            CompactArtworkView(monitor: monitor)
        } compactTrailing: {
            CompactBarsView(monitor: monitor)
        }
        // Pasa directamente de recogido a desplegado, sin esconderse entre medias.
        notch.transitionConfiguration.skipIntermediateHides = true

        // isHovering es @Published en la librería: cada vez que cambia se ejecuta este bloque.
        hoverObserver = notch.$isHovering
            .removeDuplicates()
            .sink { [weak self] isHovering in
                self?.hoverChanged(isHovering)
            }

        showCompact()
    }

    /// Despliega el notch al entrar el cursor y lo recoge al salir.
    private func hoverChanged(_ isHovering: Bool) {
        guard let screen = notchScreen() else { return }
        Task {
            if isHovering {
                await notch.expand(on: screen)
            } else {
                await notch.compact(on: screen)
            }
        }
    }

    /// Coloca el notch recogido en su sitio. Mientras está visible es cuando detecta el cursor.
    private func showCompact() {
        guard let screen = notchScreen() else { return }
        Task { await notch.compact(on: screen) }
    }

    /// Pantalla que tiene notch (la del MacBook), aunque haya un monitor externo conectado.
    private func notchScreen() -> NSScreen? {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 }
    }
}
