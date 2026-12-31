import SwiftUI

/// Pestaña Portapapeles: cuánto se guarda y de qué apps no.
struct ClipboardPreferences: View {
    @Bindable var clipboard: ClipboardHistory

    var body: some View {
        Form {
            Picker("Elementos guardados", selection: $clipboard.limit) {
                ForEach([20, 50, 100, 200, 500], id: \.self) { limit in
                    Text("\(limit)").tag(limit)
                }
            }

            Toggle(isOn: $clipboard.keepsItems) {
                Text("Conservar al cerrar la app")
                Text("Se guarda en este Mac sin cifrar. Al desactivarlo se borra.")
            }

            Picker("Tecla para pegar como texto plano", selection: $clipboard.plainTextKey) {
                ForEach("ABCDEFGHIJKLMNOPQRSTUVWXYZ".map(String.init), id: \.self) { key in
                    Text(key).tag(key)
                }
            }

            Section {
                AppListView(apps: $clipboard.excludedApps)
            } header: {
                Text("Apps excluidas")
            } footer: {
                Text("Lo que copies en estas apps no se guarda.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
