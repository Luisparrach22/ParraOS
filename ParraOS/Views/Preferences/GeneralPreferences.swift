import ServiceManagement
import SwiftUI

/// Pestaña General: abrir al iniciar sesión y pomodoro.
struct GeneralPreferences: View {
    let pomodoro: PomodoroTimer

    // El estado lo guarda macOS, no la app: también se puede cambiar desde Ajustes del Sistema.
    @State private var loginStatus = SMAppService.mainApp.status

    var body: some View {
        Form {
            Section {
                Toggle("Abrir al iniciar sesión", isOn: Binding(
                    get: { loginStatus == .enabled },
                    set: { changeOpenAtLogin(to: $0) }
                ))

                if loginStatus == .requiresApproval {
                    Text("macOS lo tiene bloqueado. Actívalo en Ajustes del Sistema → General → Ítems de inicio y extensiones.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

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
        // Al volver a la app se lee otra vez, por si se ha cambiado en Ajustes del Sistema.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            loginStatus = SMAppService.mainApp.status
        }
    }

    private func changeOpenAtLogin(to isOn: Bool) {
        // Si falla no hace falta avisar: después se lee el estado real y el interruptor vuelve a su sitio.
        if isOn {
            try? SMAppService.mainApp.register()
        } else {
            try? SMAppService.mainApp.unregister()
        }
        loginStatus = SMAppService.mainApp.status
    }
}
