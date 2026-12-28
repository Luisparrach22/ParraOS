import SwiftUI

extension PomodoroPhase {
    var color: Color {
        self == .work ? .appAmber : .appGreen
    }
}

/// Fila del pomodoro: fase, tiempo que queda y barra, con el botón empezar/pausar.
/// Sin empezar, los botones − y + cambian la duración; después se cambian por el de reiniciar.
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
                    percent: (1 - remaining / pomodoro.duration) * 100,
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

                if pomodoro.isActive {
                    Button(action: pomodoro.reset) {
                        Image(systemName: "arrow.counterclockwise")
                    }
                    .help("Reiniciar")
                } else {
                    Button {
                        pomodoro.changeWorkMinutes(by: -5)
                    } label: {
                        // El icono − es muy fino: así se puede pulsar en todo el cuadrado.
                        Image(systemName: "minus")
                            .frame(width: 14, height: 14)
                            .contentShape(Rectangle())
                    }
                    .help("Quitar 5 minutos")

                    Button {
                        pomodoro.changeWorkMinutes(by: 5)
                    } label: {
                        Image(systemName: "plus")
                            .frame(width: 14, height: 14)
                            .contentShape(Rectangle())
                    }
                    .help("Añadir 5 minutos")
                }
            }
            // Ancho de los tres botones, para que nada se mueva al empezar.
            .frame(width: 62, alignment: .leading)
            .buttonStyle(.plain)
            .font(.system(size: 13))
        }
    }
}
