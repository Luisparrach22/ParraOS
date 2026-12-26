import SwiftUI

extension PomodoroPhase {
    var color: Color {
        self == .work ? .orange : .green
    }
}

/// Fila del pomodoro: fase, tiempo que queda y barra, con los botones empezar/pausar y reiniciar.
struct PomodoroView: View {
    let pomodoro: PomodoroTimer

    var body: some View {
        HStack(spacing: 12) {
            // Se redibuja cada segundo, pero solo mientras la vista está en pantalla.
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let remaining = pomodoro.remainingTime(at: context.date)
                MetricView(
                    title: pomodoro.isActive ? pomodoro.phase.name : "Pomodoro",
                    value: Formatters.time(remaining),
                    percent: (1 - remaining / pomodoro.phase.duration) * 100,
                    color: pomodoro.phase.color
                )
            }

            HStack(spacing: 10) {
                Button(action: pomodoro.isRunning ? pomodoro.pause : pomodoro.start) {
                    Image(systemName: pomodoro.isRunning ? "pause.fill" : "play.fill")
                        // Ancho fijo para que la barra no cambie de tamaño al cambiar el icono.
                        .frame(width: 14)
                }
                .help(pomodoro.isRunning ? "Pausar" : "Empezar")

                Button(action: pomodoro.reset) {
                    Image(systemName: "arrow.counterclockwise")
                }
                .disabled(!pomodoro.isActive)
                .help("Reiniciar")
            }
            .buttonStyle(.plain)
            .font(.system(size: 13))
        }
    }
}
