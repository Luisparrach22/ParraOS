import SwiftUI

/// Pestaña Atajos: el atajo de cada acción, que se puede grabar o quitar.
struct ShortcutPreferences: View {
    let shortcuts: GlobalShortcuts

    var body: some View {
        Form {
            Section {
                ForEach(ShortcutAction.allCases.filter { !$0.isForWindows }, id: \.self) { action in
                    row(action)
                }
            } footer: {
                Text("Pulsa en un atajo para cambiarlo. Con ⌫ se quita y con ⎋ se cancela.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                ForEach(ShortcutAction.allCases.filter(\.isForWindows), id: \.self) { action in
                    row(action)
                }
            } header: {
                Text("Colocar la ventana activa")
            } footer: {
                Text("Necesita el permiso de Accesibilidad: sin él, macOS no deja mover ventanas de otras apps.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private func row(_ action: ShortcutAction) -> some View {
        LabeledContent {
            ShortcutButton(id: action.rawValue, shortcut: shortcuts.shortcuts[action], shortcuts: shortcuts) {
                shortcuts.change(action, to: $0)
            }
        } label: {
            Text(action.name)
            if shortcuts.failedActions.contains(action), shortcuts.recordingID == nil {
                Text("Ya lo usa otra app")
                    .foregroundStyle(Color.appRed)
            }
        }
    }
}
