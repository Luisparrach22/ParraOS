import SwiftUI

/// Contenido de la ventana de Preferencias, con un apartado por función.
struct PreferencesView: View {
    let pomodoro: PomodoroTimer

    var body: some View {
        Form {
            Section("Pomodoro") {
                Stepper("Concentración: \(pomodoro.workMinutes) min") {
                    pomodoro.changeWorkMinutes(by: 5)
                } onDecrement: {
                    pomodoro.changeWorkMinutes(by: -5)
                }
                // Con el pomodoro empezado no se puede cambiar la duración, igual que en el panel.
                .disabled(pomodoro.isActive)
            }
        }
        .formStyle(.grouped)
        .frame(width: 380)
        .fixedSize()
    }
}
