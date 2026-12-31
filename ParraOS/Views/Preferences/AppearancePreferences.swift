import SwiftUI

/// Pestaña Apariencia: modo claro u oscuro y transparencia del panel.
struct AppearancePreferences: View {
    @AppStorage(AppAppearance.key) private var appearance = AppAppearance.system
    @AppStorage(PanelBackground.opacityKey) private var opacity = PanelBackground.defaultOpacity

    var body: some View {
        Form {
            Picker("Modo", selection: $appearance) {
                ForEach(AppAppearance.allCases, id: \.self) { appearance in
                    Text(appearance.name).tag(appearance)
                }
            }
            .onChange(of: appearance) { appearance.apply() }

            // Antes de macOS 26 el fondo es un material del sistema, que no se puede ajustar.
            if #available(macOS 26.0, *) {
                Slider(value: $opacity, in: 0.3...1) {
                    Text("Fondo del panel")
                } minimumValueLabel: {
                    Text("Transparente")
                } maximumValueLabel: {
                    Text("Opaco")
                }
            }
        }
        .formStyle(.grouped)
    }
}
