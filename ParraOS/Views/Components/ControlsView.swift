import SwiftUI

/// Tarjeta del panel con los controles rápidos.
struct ControlsView: View {
    let controls: AppControls

    var body: some View {
        @Bindable var screenDimmer = controls.screenDimmer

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

            HStack(spacing: 8) {
                Image(systemName: "laptopcomputer")
                    .foregroundStyle(.secondary)
                    .frame(width: 16)
                Text("Con la tapa cerrada")
                    .foregroundStyle(.secondary)
                Spacer()
                Toggle("Con la tapa cerrada", isOn: Binding(
                    get: { controls.lidSleepBlocker.isActive },
                    set: { controls.lidSleepBlocker.change(to: $0) }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
            }
            .help("Mantiene despierto el Mac aunque se cierre la tapa")
            if controls.lidSleepBlocker.isActive {
                Text("Cerrado gasta batería y se calienta más: no lo guardes en una funda.")
                    .font(.caption)
                    .foregroundStyle(Color.appAmber)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            HStack(spacing: 8) {
                Image(systemName: "keyboard")
                    .foregroundStyle(.secondary)
                    .frame(width: 16)
                Text("Limpiar el teclado")
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Bloquear", action: controls.keyboardCleaner.start)
                    .controlSize(.small)
            }
            .help("Bloquea el teclado 2 minutos para poder limpiarlo")

            if !screenDimmer.externalScreens.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "sun.max")
                        .foregroundStyle(.secondary)
                        .frame(width: 16)
                    Text("Monitores")
                        .foregroundStyle(.secondary)
                    Slider(value: $screenDimmer.brightness, in: ScreenDimmer.minimumBrightness...1)
                        .controlSize(.mini)
                }
                .help("Brillo de los monitores externos")
            }
        }
    }
}
