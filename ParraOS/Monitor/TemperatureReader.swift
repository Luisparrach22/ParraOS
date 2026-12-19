import Foundation
import IOKit

// Funciones privadas de IOKit para leer los sensores de temperatura. Apple no las documenta,
// pero son las que usan apps como Stats. @_silgen_name enlaza con ellas por su nombre.
@_silgen_name("IOHIDEventSystemClientCreate")
private func IOHIDEventSystemClientCreate(_ allocator: CFAllocator?) -> Unmanaged<AnyObject>?
@_silgen_name("IOHIDEventSystemClientSetMatching")
private func IOHIDEventSystemClientSetMatching(_ client: AnyObject, _ matching: CFDictionary) -> Int32
@_silgen_name("IOHIDEventSystemClientCopyServices")
private func IOHIDEventSystemClientCopyServices(_ client: AnyObject) -> Unmanaged<CFArray>?
@_silgen_name("IOHIDServiceClientCopyProperty")
private func IOHIDServiceClientCopyProperty(_ service: AnyObject, _ key: CFString) -> Unmanaged<AnyObject>?
@_silgen_name("IOHIDServiceClientCopyEvent")
private func IOHIDServiceClientCopyEvent(_ service: AnyObject, _ type: Int64, _ options: Int32, _ timestamp: Int64) -> Unmanaged<AnyObject>?
@_silgen_name("IOHIDEventGetFloatValue")
private func IOHIDEventGetFloatValue(_ event: AnyObject, _ field: Int32) -> Double

/// Lee la temperatura del chip (media de sus sensores "tdie") y de la batería.
/// Es una ruta no documentada: si falla devuelve nil y la vista muestra "N/D".
/// Cada lectura tarda unos 20 ms (cada sensor es una consulta al sistema) y la temperatura
/// cambia despacio, así que solo se lee cada 5 segundos.
final class TemperatureReader {
    // Tipo de evento "temperatura" en IOHIDEvent.
    private let temperatureEventType: Int64 = 15

    // El cliente se guarda para que los sensores sigan siendo válidos mientras la app esté abierta.
    private var client: AnyObject?
    private var chipSensors: [AnyObject] = []
    private var batterySensors: [AnyObject] = []

    private var lastReading: (chip: Double?, battery: Double?) = (nil, nil)
    private var lastReadingTime: Date?

    init() {
        // La lista de sensores se prepara una sola vez, porque pedirla tarda bastante.
        client = IOHIDEventSystemClientCreate(kCFAllocatorDefault)?.takeRetainedValue()
        guard let client else { return }

        // Página 0xff00, uso 5: los sensores de temperatura de Apple.
        _ = IOHIDEventSystemClientSetMatching(client, ["PrimaryUsagePage": 0xff00, "PrimaryUsage": 5] as CFDictionary)
        let sensors = IOHIDEventSystemClientCopyServices(client)?.takeRetainedValue() as? [AnyObject] ?? []

        for sensor in sensors {
            let name = IOHIDServiceClientCopyProperty(sensor, "Product" as CFString)?.takeRetainedValue() as? String ?? ""
            if name.contains("tdie") {
                chipSensors.append(sensor)
            } else if name == "gas gauge battery" {
                batterySensors.append(sensor)
            }
        }
    }

    /// Temperaturas en °C del chip y de la batería (nil si no hay dato). Se renuevan cada 5 segundos.
    func readTemperatures() -> (chip: Double?, battery: Double?) {
        if let lastReadingTime, Date().timeIntervalSince(lastReadingTime) < 5 {
            return lastReading
        }
        lastReading = (TemperatureReader.average(read(chipSensors)), TemperatureReader.average(read(batterySensors)))
        lastReadingTime = Date()
        return lastReading
    }

    /// Fórmula pura: media de las temperaturas, o nil si no hay ninguna.
    static func average(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    /// Lee el valor actual de cada sensor de la lista.
    private func read(_ sensors: [AnyObject]) -> [Double] {
        var values: [Double] = []
        for sensor in sensors {
            guard let event = IOHIDServiceClientCopyEvent(sensor, temperatureEventType, 0, 0)?.takeRetainedValue() else { continue }
            // El campo del valor es el tipo de evento desplazado 16 bits.
            let value = IOHIDEventGetFloatValue(event, Int32(temperatureEventType << 16))
            // Algunos sensores devuelven valores sin sentido (negativos); se descartan.
            if value > 0 {
                values.append(value)
            }
        }
        return values
    }
}
