import SwiftUI

/// Colores de la app, más suaves que los del sistema. Se leen bien en modo claro y oscuro.
extension Color {
    static let appGreen = Color(red: 0.13, green: 0.77, blue: 0.53)
    static let appAmber = Color(red: 0.98, green: 0.69, blue: 0.14)
    static let appRed = Color(red: 0.95, green: 0.31, blue: 0.36)
}

extension View {
    /// Tarjeta del panel con el efecto Liquid Glass. Antes de macOS 26 no existe, así que se usa un fondo semitransparente.
    @ViewBuilder
    func card() -> some View {
        let content = self
            .padding(12)
            .frame(maxWidth: .infinity)

        if #available(macOS 26.0, *) {
            // .clear es la variante más transparente: el fondo del panel ya es cristal esmerilado.
            content.glassEffect(.clear, in: .rect(cornerRadius: 16))
        } else {
            content.background(.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
        }
    }
}
