import SwiftUI

/// Colores de la app, más suaves que los del sistema. Se leen bien en modo claro y oscuro.
extension Color {
    static let appGreen = Color(red: 0.13, green: 0.77, blue: 0.53)
    static let appAmber = Color(red: 0.98, green: 0.69, blue: 0.14)
    static let appRed = Color(red: 0.95, green: 0.31, blue: 0.36)

    /// Color de un consumo: verde si es bajo, ámbar a partir del 50 % y rojo a partir del 80 %.
    static func usage(_ percent: Double) -> Color {
        if percent >= 80 {
            return .appRed
        } else if percent >= 50 {
            return .appAmber
        }
        return .appGreen
    }
}

extension View {
    /// Fondo del panel con el efecto Liquid Glass.
    func panelBackground() -> some View {
        modifier(PanelBackground())
    }

    /// Tarjeta para cada apartado del panel.
    func card() -> some View {
        let shape = RoundedRectangle(cornerRadius: 14)

        return self
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(Color.primary.opacity(0.08), in: shape)
            .overlay { shape.strokeBorder(Color.primary.opacity(0.08)) }
    }
}

/// Antes de macOS 26 no existe Liquid Glass, así que se usa un material translúcido.
struct PanelBackground: ViewModifier {
    static let opacityKey = "panelOpacity"
    // Con menos opacidad el texto no se lee bien cuando hay una ventana blanca detrás.
    static let defaultOpacity = 0.7

    @AppStorage(opacityKey) private var opacity = defaultOpacity

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 24)

        if #available(macOS 26.0, *) {
            // El tinte es claro u oscuro según el modo de la app.
            content
                .glassEffect(.clear.tint(Color(nsColor: .windowBackgroundColor).opacity(opacity)), in: shape)
                .overlay { shape.strokeBorder(.primary.opacity(0.12)) }
        } else {
            content.background(.regularMaterial, in: shape)
        }
    }
}
