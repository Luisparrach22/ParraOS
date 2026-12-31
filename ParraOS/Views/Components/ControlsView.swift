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
