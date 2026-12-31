import SwiftUI

/// Pestaña Bloqueo: apps que se cierran en cuanto se abren.
struct AppBlockerPreferences: View {
    @Bindable var appBlocker: AppBlocker

    var body: some View {
        Form {
            Section {
                AppListView(apps: $appBlocker.blockedApps)
            } header: {
                Text("Apps bloqueadas")
            } footer: {
                Text("Se cierran en cuanto intentan abrirse, sin preguntar.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
