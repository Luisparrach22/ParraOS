import SwiftUI

/// Botón que enseña un atajo y graba uno nuevo al pulsarlo.
struct ShortcutButton: View {
    /// Distingue este botón de los demás, porque solo se graba uno a la vez.
    let id: String
    let shortcut: Shortcut?
    let shortcuts: GlobalShortcuts
    let change: (Shortcut?) -> Void

    var body: some View {
        let isRecording = shortcuts.recordingID == id

        Button {
            isRecording ? shortcuts.stopRecording() : shortcuts.startRecording(id, change: change)
        } label: {
            Text(isRecording ? "Pulsa las teclas…" : shortcut?.text ?? "Sin atajo")
                .frame(minWidth: 110)
        }
        .onDisappear {
            if isRecording {
                shortcuts.stopRecording()
            }
        }
    }
}
