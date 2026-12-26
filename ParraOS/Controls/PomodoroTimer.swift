import AppKit
import Observation

/// Fases del pomodoro: 25 minutos de concentración y 5 de descanso.
enum PomodoroPhase {
    case work, rest

    var name: String {
        self == .work ? "Concentración" : "Descanso"
    }

    /// Duración en segundos.
    var duration: TimeInterval {
        self == .work ? 25 * 60 : 5 * 60
    }
}

/// Temporizador pomodoro. Al acabar la concentración empieza solo el descanso, y al acabar el descanso se para.
/// No cuenta segundo a segundo: guarda la hora a la que termina la fase y programa un único aviso para entonces.
/// Las vistas calculan el tiempo que queda solo mientras se ven.
@Observable
final class PomodoroTimer {
    private(set) var phase = PomodoroPhase.work
    /// Hora a la que termina la fase, o nil si está parado o en pausa.
    private(set) var endDate: Date?
    // Segundos que quedaban al pausar.
    private var pausedTime = PomodoroPhase.work.duration

    @ObservationIgnored private var timer: Timer?

    var isRunning: Bool {
        endDate != nil
    }

    /// Está en marcha o pausado a medias (hay algo que enseñar en el notch recogido).
    var isActive: Bool {
        isRunning || phase == .rest || pausedTime < phase.duration
    }

    /// Segundos que quedan de la fase en el momento indicado.
    func remainingTime(at date: Date) -> TimeInterval {
        guard let endDate else { return pausedTime }
        // Nunca más que la fase entera: al empezar, la vista puede traer una hora un poco anterior.
        return min(max(endDate.timeIntervalSince(date), 0), phase.duration)
    }

    func start() {
        endDate = Date().addingTimeInterval(pausedTime)
        // En modo .common para que avise aunque haya un menú abierto.
        let timer = Timer(timeInterval: pausedTime, repeats: false) { [weak self] _ in
            self?.finishPhase()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func pause() {
        pausedTime = remainingTime(at: Date())
        endDate = nil
        timer?.invalidate()
    }

    /// Vuelve al principio de la concentración, sin empezar.
    func reset() {
        change(to: .work)
    }

    /// Avisa con un sonido y pasa a la fase siguiente.
    func finishPhase() {
        NSSound(named: "Glass")?.play()
        if phase == .work {
            change(to: .rest)
            start()
        } else {
            reset()
        }
    }

    private func change(to newPhase: PomodoroPhase) {
        timer?.invalidate()
        endDate = nil
        phase = newPhase
        pausedTime = newPhase.duration
    }
}
