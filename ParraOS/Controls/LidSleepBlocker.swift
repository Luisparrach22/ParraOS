import AppKit
import IOKit.pwr_mgt
import Observation

/// Mantiene despierto el Mac aunque se cierre la tapa. Siempre empieza desactivado.
/// Al contrario que en SleepBlocker, macOS no lo quita solo al cerrar la app: hay que restaurarlo.
@Observable
final class LidSleepBlocker {
    /// Se guarda mientras está activado, para saber al arrancar si la app se cerró mal.
    static let activeKey = "lidSleepBlocked"

    private(set) var isActive = false
    @ObservationIgnored private var assertionID: IOPMAssertionID = 0
    @ObservationIgnored private let blockLidSleep: (Bool) -> Bool

    /// Los tests usan otra función para no cambiar el ajuste del Mac.
    init(blockLidSleep: @escaping (Bool) -> Bool = LidSleepBlocker.changeInMacOS) {
        self.blockLidSleep = blockLidSleep
        if UserDefaults.standard.bool(forKey: Self.activeKey) {
            restore()
        }
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            self?.change(to: false)
        }
    }

    func change(to isOn: Bool) {
        guard isOn != isActive else { return }

        if isOn {
            // Se apunta antes de activarlo, por si la app se cierra justo después.
            UserDefaults.standard.set(true, forKey: Self.activeKey)
            guard blockLidSleep(true) else {
                restore()
                return
            }
            // Con la tapa cerrada nadie toca el Mac: sin esto se dormiría por inactividad.
            IOPMAssertionCreateWithName(
                kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "ParraOS mantiene el Mac despierto con la tapa cerrada" as CFString,
                &assertionID
            )
            isActive = true
        } else {
            IOPMAssertionRelease(assertionID)
            restore()
            isActive = false
        }
    }

    private func restore() {
        // Si falla, sigue apuntado para volver a intentarlo en el próximo arranque.
        if blockLidSleep(false) {
            UserDefaults.standard.removeObject(forKey: Self.activeKey)
        }
    }

    /// Se lo pide directamente al sistema de energía. A diferencia de "pmset disablesleep", no necesita
    /// la contraseña de administrador y se pierde al reiniciar el Mac.
    private static func changeInMacOS(to isBlocked: Bool) -> Bool {
        let connection = IOPMFindPowerManagement(mach_port_t(MACH_PORT_NULL))
        guard connection != 0 else { return false }
        defer { IOServiceClose(connection) }

        var value: UInt64 = isBlocked ? 1 : 0
        var outputCount: UInt32 = 0
        return IOConnectCallScalarMethod(connection, UInt32(kPMSetClamshellSleepState), &value, 1, nil, &outputCount) == kIOReturnSuccess
    }
}
