import SwiftUI

/// Pestaña Ventanas: cómo se colocan al arrastrarlas.
struct WindowPreferences: View {
    @Bindable var dragger: WindowDragger

    var body: some View {
        Form {
            Section {
                Toggle("Colocar al arrastrar a los bordes", isOn: $dragger.isEnabled)
                Toggle("Solo con ⇧ pulsada", isOn: $dragger.needsShift)
                    .disabled(!dragger.isEnabled)
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(dragger.needsShift ? "Sin ⇧ la ventana se mueve sin colocarse." : "Con ⇧ pulsada la ventana se mueve sin colocarse.")
                    Text("Con ⌘ se encaja en el hueco libre. Al cambiar de tamaño con ⌘ una ventana pegada a otra, cambian las dos.")
                    if dragger.isEnabled, Self.isMacOSTilingEnabled {
                        Text("macOS también coloca ventanas en los bordes. Para que no se mezclen, desactívalo en Ajustes del Sistema → Escritorio y Dock.")
                            .foregroundStyle(Color.appAmber)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    /// Ajuste de macOS "Arrastra las ventanas a los bordes de la pantalla". Si nunca se ha tocado, está activado.
    private static var isMacOSTilingEnabled: Bool {
        UserDefaults(suiteName: "com.apple.WindowManager")?.object(forKey: "EnableTilingByEdgeDrag") as? Bool ?? true
    }
}
