import SwiftUI

/// Aviso que se ve mientras el teclado está bloqueado.
struct KeyboardCleaningView: View {
    let cleaner: KeyboardCleaner

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "keyboard")
                .font(.system(size: 40))
            Text("Teclado bloqueado")
                .font(.title2.bold())
            Text("Ya puedes limpiarlo. Evita el botón de encendido, que sigue funcionando.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text("Se desbloquea solo en \(cleaner.secondsLeft) s")
                .monospacedDigit()
                .foregroundStyle(.secondary)
            Button("Desbloquear", action: cleaner.stop)
                .controlSize(.large)
        }
        .padding(24)
        .frame(width: 320)
        .foregroundStyle(Color.primary, Color.primary.opacity(0.75), Color.primary.opacity(0.5))
        .panelBackground()
    }
}
