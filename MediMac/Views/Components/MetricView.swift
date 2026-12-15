import SwiftUI

/// Fila de una métrica: nombre y valor arriba, barra de progreso debajo.
struct MetricView: View {
    let title: String
    let value: String
    /// Porcentaje de 0 a 100 para la barra. Si es nil (GPU sin dato) la barra se queda vacía.
    let percent: Double?

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text(title)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(value)
                    .monospacedDigit()
            }
            ProgressView(value: percent ?? 0, total: 100)
        }
    }
}
