import Foundation
import IOKit.pwr_mgt
import Observation

/// Mantiene despiertos el Mac y la pantalla mientras está activado.
/// Al cerrar la app, macOS lo desactiva solo.
@Observable
final class SleepBlocker {
    private(set) var isActive = false
    @ObservationIgnored private var assertionID: IOPMAssertionID = 0

    func change(to isOn: Bool) {
        guard isOn != isActive else { return }

        if isOn {
            let result = IOPMAssertionCreateWithName(
                kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "ParraOS mantiene el Mac despierto" as CFString,
                &assertionID
            )
            isActive = result == kIOReturnSuccess
        } else {
            IOPMAssertionRelease(assertionID)
            isActive = false
        }
    }
}
