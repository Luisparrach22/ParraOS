import Carbon.HIToolbox
import SwiftUI

/// Pestaña Atajos: el atajo de cada acción, que se puede grabar o quitar.
struct ShortcutPreferences: View {
    let shortcuts: GlobalShortcuts

    // Acción que está esperando a que se pulse su atajo nuevo.
    @State private var recordingAction: ShortcutAction?
    @State private var keyMonitor: Any?

    var body: some View {
        Form {
            Section {
                ForEach(ShortcutAction.allCases.filter { $0.windowPosition == nil }, id: \.self) { action in
                    row(action)
                }
            } footer: {
                Text("Pulsa en un atajo para cambiarlo. Con ⌫ se quita y con ⎋ se cancela.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                ForEach(ShortcutAction.allCases.filter { $0.windowPosition != nil }, id: \.self) { action in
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
        .onDisappear(perform: stopRecording)
    }

    private func row(_ action: ShortcutAction) -> some View {
        LabeledContent {
            Button {
                recordingAction == action ? stopRecording() : startRecording(action)
            } label: {
                Text(recordingAction == action ? "Pulsa las teclas…" : shortcuts.shortcuts[action]?.text ?? "Sin atajo")
                    .frame(minWidth: 110)
            }
        } label: {
            Text(action.name)
            if shortcuts.failedActions.contains(action), recordingAction == nil {
                Text("Ya lo usa otra app")
                    .foregroundStyle(Color.appRed)
            }
        }
    }

    private func startRecording(_ action: ShortcutAction) {
        stopRecording()
        recordingAction = action
        shortcuts.pause()

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if let shortcut = Shortcut(event: event) {
                shortcuts.change(action, to: shortcut)
                stopRecording()
            } else if Int(event.keyCode) == kVK_Delete {
                shortcuts.change(action, to: nil)
                stopRecording()
            } else if Int(event.keyCode) == kVK_Escape {
                stopRecording()
            }
            // Con nil la tecla no llega a la ventana.
            return nil
        }
    }

    private func stopRecording() {
        guard let keyMonitor else { return }
        NSEvent.removeMonitor(keyMonitor)
        self.keyMonitor = nil
        recordingAction = nil
        shortcuts.resume()
    }
}
