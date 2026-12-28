import SwiftUI

/// Fila de una métrica: nombre y valor arriba, barra de progreso debajo.
struct MetricView: View {
    let title: String
    let value: String
    /// Porcentaje de 0 a 100 para la barra. Si es nil (GPU sin dato) la barra se queda vacía.
    let percent: Double?
    var color = Color.accentColor

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text(title)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(value)
                    .monospacedDigit()
            }
            // Barra hecha con SwiftUI en vez de ProgressView para poder usar .drawingGroup() en el notch.
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.15))
                    Capsule()
                        .fill(color)
                        .frame(width: geometry.size.width * (percent ?? 0) / 100)
                }
            }
            .frame(height: 6)
        }
    }
}
