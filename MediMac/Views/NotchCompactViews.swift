import SwiftUI

// Vistas de los dos lados del notch recogido, como la Dynamic Island del iPhone.
// Sin música no muestran nada y el notch se ve normal.

/// Lado izquierdo: la carátula de la canción que suena.
struct CompactArtworkView: View {
    let monitor: SystemMonitor

    var body: some View {
        if let nowPlaying = monitor.nowPlaying {
            ArtworkView(image: nowPlaying.artwork, size: 20)
        }
    }
}

/// Lado derecho: barras de sonido que se mueven mientras suena la música.
struct CompactBarsView: View {
    let monitor: SystemMonitor

    // Velocidad de cada barra, distintas para que no suban y bajen todas a la vez.
    private let speeds: [Double] = [5.0, 7.5, 6.0, 8.5]

    var body: some View {
        if let nowPlaying = monitor.nowPlaying {
            // TimelineView redibuja las barras en cada fotograma; en pausa se para.
            TimelineView(.animation(paused: !nowPlaying.isPlaying)) { context in
                let time = context.date.timeIntervalSinceReferenceDate

                HStack(spacing: 2) {
                    ForEach(0..<speeds.count, id: \.self) { index in
                        Capsule()
                            .frame(width: 3, height: nowPlaying.isPlaying ? 4 + 12 * abs(sin(time * speeds[index])) : 4)
                    }
                }
                .frame(height: 16)
            }
        }
    }
}
