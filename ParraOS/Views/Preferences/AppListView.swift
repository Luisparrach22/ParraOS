import SwiftUI

/// Lista de apps que se puede editar, con su icono y su nombre. Guarda sus identificadores.
struct AppListView: View {
    @Binding var apps: [String]

    var body: some View {
        ForEach(apps, id: \.self) { app in
            HStack {
                // Si se ha desinstalado no hay archivo: se enseña el identificador para poder quitarla.
                if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app) {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                        .resizable()
                        .frame(width: 20, height: 20)
                    Text(FileManager.default.displayName(atPath: url.path))
                } else {
                    Text(app)
                }
                Spacer()
                Button {
                    apps.removeAll { $0 == app }
                } label: {
                    Image(systemName: "minus.circle.fill")
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Quitar de la lista")
            }
        }

        Button("Añadir app…", action: addApps)
    }

    private func addApps() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.prompt = "Añadir"
        guard panel.runModal() == .OK else { return }

        for url in panel.urls {
            if let app = Bundle(url: url)?.bundleIdentifier, !apps.contains(app) {
                apps.append(app)
            }
        }
    }
}
