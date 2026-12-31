import SwiftUI

/// Tarjeta del panel con los controles rápidos.
struct ControlsView: View {
    let controls: AppControls

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: controls.sleepBlocker.isActive ? "cup.and.saucer.fill" : "cup.and.saucer")
                    .foregroundStyle(.secondary)
                    .frame(width: 16)
                Text("Mantener despierto")
                    .foregroundStyle(.secondary)
                Spacer()
                Toggle("Mantener despierto", isOn: Binding(
                    get: { controls.sleepBlocker.isActive },
                    set: { controls.sleepBlocker.change(to: $0) }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
            }
        }
    }
}
