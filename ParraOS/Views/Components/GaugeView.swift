import SwiftUI

/// Medidor circular de consumo: el anillo se llena con el porcentaje y cambia de color según lo alto que sea.
struct GaugeView: View {
    let title: String
    /// Porcentaje de 0 a 100. Si es nil (GPU sin dato) el anillo se queda vacío.
    let percent: Double?

    var body: some View {
        let color = Color.usage(percent ?? 0)

        ZStack {
            // La parte vacía del anillo lleva el mismo color, muy suave.
            Circle()
                .stroke(color.opacity(0.2), lineWidth: 6)
            Circle()
                .trim(from: 0, to: (percent ?? 0) / 100)
                .stroke(color.gradient, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                // Sin girarlo empezaría a llenarse por la derecha.
                .rotationEffect(.degrees(-90))

            VStack(spacing: 1) {
                Text(Formatters.percent(percent))
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                Text(title)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 64, height: 64)
        // El trazo sale la mitad de su grosor por fuera del círculo.
        .padding(3)
    }
}
