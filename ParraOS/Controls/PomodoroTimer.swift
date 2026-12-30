import AppKit
import Observation

/// Fases del pomodoro.
enum PomodoroPhase {
    case work, rest

    var name: String {
        self == .work ? "Concentración" : "Descanso"
    }
}

/// Temporizador pomodoro. Al acabar la concentración empieza solo el descanso, y al acabar el descanso se para.
/// No cuenta segundo a segundo: guarda la hora a la que termina la fase y programa un único aviso para entonces.
/// Las vistas calculan el tiempo que queda solo mientras se ven.
@Observable
final class PomodoroTimer {
    static let workMinutesKey = "pomodoroWorkMinutes"

    private(set) var phase = PomodoroPhase.work
    /// Minutos de concentración (25 si el usuario no ha elegido otros). El descanso siempre dura 5.
    private(set) var workMinutes = UserDefaults.standard.object(forKey: workMinutesKey) as? Int ?? 25
    /// Hora a la que termina la fase, o nil si está parado o en pausa.
    private(set) var endDate: Date?
    // Segundos que quedaban al pausar.
    private var pausedTime: TimeInterval = 0

    @ObservationIgnored private var timer: Timer?

    init() {
        pausedTime = duration
    }

    /// Duración de la fase actual en segundos.
    var duration: TimeInterval {
        phase == .work ? TimeInterval(workMinutes * 60) : 5 * 60
    }

    var isRunning: Bool {
        endDate != nil
    }

    /// Está en marcha o pausado a medias (hay algo que enseñar en el notch recogido).
    var isActive: Bool {
        isRunning || phase == .rest || pausedTime < duration
    }

    /// Segundos que quedan de la fase en el momento indicado.
    func remainingTime(at date: Date) -> TimeInterval {
        guard let endDate else { return pausedTime }
        // Nunca más que la fase entera: al empezar, la vista puede traer una hora un poco anterior.
        return min(max(endDate.timeIntervalSince(date), 0), duration)
    }

    /// Suma o resta minutos a la concentración, entre 5 y 120. Solo se usa con el pomodoro sin empezar.
    func changeWorkMinutes(by minutes: Int) {
        workMinutes = min(max(workMinutes + minutes, 5), 120)
        UserDefaults.standard.set(workMinutes, forKey: Self.workMinutesKey)
        pausedTime = duration
    }

    func start() {
        endDate = Date().addingTimeInterval(pausedTime)
        // En modo .common para que avise aunque haya un menú abierto.
        let timer = Timer(timeInterval: pausedTime, repeats: false) { [weak self] _ in
            guard let self else { return }
            // Se avisa aquí y no en finishPhase para que los tests no apunten pomodoros falsos.
            if phase == .work {
                sendToN8n()
            }
            finishPhase()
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

    /// Envía los minutos a n8n, que los apunta en Google Sheets. Si n8n no está abierto, ese pomodoro no se apunta.
    private func sendToN8n() {
        var request = URLRequest(url: URL(string: "http://localhost:5678/webhook/pomodoro")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("{\"minutos\": \(workMinutes)}".utf8)
        URLSession.shared.dataTask(with: request).resume()
    }

    private func change(to newPhase: PomodoroPhase) {
        timer?.invalidate()
        endDate = nil
        phase = newPhase
        pausedTime = duration
    }
}
