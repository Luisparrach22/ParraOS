import AppKit

// Funciones privadas de macOS para saber los escritorios que hay. Apple no tiene ninguna pública.
@_silgen_name("CGSMainConnectionID")
private func CGSMainConnectionID() -> Int32
@_silgen_name("CGSCopyManagedDisplaySpaces")
private func CGSCopyManagedDisplaySpaces(_ connection: Int32, _ display: CFString?) -> Unmanaged<CFArray>?

/// Cambia de escritorio sin la animación de macOS. No hay una función para ello, así que imita un gesto del trackpad
/// tan rápido que no da tiempo a animarlo. La idea y los datos del gesto son del proyecto InstantSpaceSwitcher
/// (licencia MIT): https://github.com/jurplel/InstantSpaceSwitcher
@MainActor
final class SpaceSwitcher {
    /// Último cambio pedido.
    private var lastSwitch: (display: String, index: Int, date: Date)?

    /// Pasa al escritorio siguiente (1) o al anterior (-1) de la pantalla donde está el ratón.
    func move(by offset: Int) {
        guard Accessibility.request(), let current = currentSpace() else { return }

        var index = current.index
        // Justo después de un cambio macOS todavía da el escritorio antiguo: se usa el que se pidió.
        if let lastSwitch, lastSwitch.display == current.display, Date().timeIntervalSince(lastSwitch.date) < 1 {
            index = lastSwitch.index
        }
        // Pasarse del último deja la pantalla en negro unos segundos.
        let target = index + offset
        guard (0..<current.count).contains(target) else { return }

        lastSwitch = (current.display, target, Date())
        for phase in SpaceGesture.Phase.allCases {
            SpaceGesture.post(phase, toNext: offset > 0)
        }
    }

    /// Escritorio que se ve en la pantalla del ratón, contando las apps a pantalla completa.
    private func currentSpace() -> (display: String, index: Int, count: Int)? {
        let displays = CGSCopyManagedDisplaySpaces(CGSMainConnectionID(), nil)?.takeRetainedValue() as? [[String: Any]] ?? []
        let mouseDisplay = Self.mouseDisplayID()
        // Si las pantallas comparten escritorios, solo hay una entrada y no lleva el identificador de ninguna.
        guard let display = displays.first(where: { $0["Display Identifier"] as? String == mouseDisplay }) ?? displays.first,
              let spaces = display["Spaces"] as? [[String: Any]],
              let current = (display["Current Space"] as? [String: Any])?["id64"] as? Int,
              let index = spaces.firstIndex(where: { $0["id64"] as? Int == current }) else { return nil }
        return (display["Display Identifier"] as? String ?? "", index, spaces.count)
    }

    private static func mouseDisplayID() -> String? {
        let screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) }
        guard let number = screen?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID,
              let uuid = CGDisplayCreateUUIDFromDisplayID(number)?.takeRetainedValue() else { return nil }
        return CFUUIDCreateString(nil, uuid) as String
    }
}

/// Gesto de deslizar entre escritorios, con el formato que espera macOS 27.
enum SpaceGesture {
    enum Phase: UInt32, CaseIterable {
        case began = 1, changed = 2, ended = 4
    }

    /// Lo mínimo que se puede mover, para que no haya nada que animar.
    private static let progress = 0.000016
    /// Al soltar tan rápido, macOS da el cambio por hecho.
    private static let velocity = 9999.0

    static func post(_ phase: Phase, toNext: Bool) {
        // macOS interpreta el gesto según el ajuste "Desplazamiento natural", activado si nunca se ha tocado.
        let isNatural = UserDefaults.standard.object(forKey: "com.apple.swipescrolldirection") as? Bool ?? true
        let sign: Double = toNext == isNatural ? -1 : 1

        // Cada gesto va acompañado de otro evento vacío: sin él, el Dock no le hace caso.
        guard let swipe = event(phase, sign: sign), let companion = CGEvent(source: nil) else { return }
        companion.setIntegerValueField(field(55), value: 29)
        swipe.post(tap: .cgSessionEventTap)
        companion.post(tap: .cgSessionEventTap)
    }

    /// Los números de los campos no están documentados: son los que lleva un gesto real del trackpad.
    static func event(_ phase: Phase, sign: Double) -> CGEvent? {
        guard let event = CGEvent(source: nil) else { return nil }
        event.setIntegerValueField(field(55), value: 30)                    // Tipo: gesto del Dock
        event.setIntegerValueField(field(110), value: 23)                   // Deslizar
        event.setIntegerValueField(field(123), value: 1)                    // En horizontal
        event.setIntegerValueField(field(132), value: Int64(phase.rawValue))
        event.setIntegerValueField(field(134), value: Int64(phase.rawValue))
        event.setDoubleValueField(field(124), value: sign * progress)
        event.setDoubleValueField(field(125), value: 0.1)                   // Posición
        event.setDoubleValueField(field(138), value: 3)
        event.setDoubleValueField(field(169), value: Double(mach_absolute_time()))
        if phase == .ended {
            event.setDoubleValueField(field(129), value: sign * velocity)
        }

        // Desde macOS 27 también hay que añadir al final los datos del trackpad, como un campo más del evento.
        guard var data = event.data as Data? else { return nil }
        let trackpad = trackpadData(phase, sign: sign, timestamp: event.timestamp)
        append(UInt16(trackpad.count).bigEndian, to: &data)
        append(UInt16(4205).bigEndian, to: &data)
        data.append(trackpad)
        return CGEvent(withDataAllocator: nil, data: data as CFData)
    }

    /// Lo que mandaría el trackpad: una cabecera, el gesto y, al soltar, la velocidad.
    static func trackpadData(_ phase: Phase, sign: Double, timestamp: UInt64) -> Data {
        var data = Data()
        append(timestamp, to: &data)
        append(UInt64(0), to: &data)
        let header: [UInt32] = [0, 0, phase == .ended ? 2 : 1]
        // Tamaño, tipo, fase, nivel, posición (x, y, z) y máscara.
        let swipe: [UInt32] = [40, 23, phase.rawValue << 24, 0, fixedPoint(0.1), 0, 0, 0]
        for number in header + swipe {
            append(number, to: &data)
        }
        append(UInt16(1), to: &data) // En horizontal
        append(UInt16(3), to: &data) // Gesto del Dock
        append(fixedPoint(sign * progress), to: &data)

        if phase == .ended {
            // Tamaño, tipo, opciones, nivel y velocidad (x, y, z).
            let speed: [UInt32] = [28, 9, 0, 1, fixedPoint(sign * velocity), 0, 0]
            for number in speed {
                append(number, to: &data)
            }
        }
        return data
    }

    /// Número con decimales en 32 bits: 16 para la parte entera y 16 para los decimales.
    private static func fixedPoint(_ value: Double) -> UInt32 {
        UInt32(bitPattern: Int32(value * 65_536))
    }

    private static func append<Number: FixedWidthInteger>(_ number: Number, to data: inout Data) {
        withUnsafeBytes(of: number) { data.append(contentsOf: $0) }
    }

    private static func field(_ number: UInt32) -> CGEventField {
        CGEventField(rawValue: number)!
    }
}
