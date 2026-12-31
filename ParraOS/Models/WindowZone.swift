import Foundation

/// Zona de la pantalla definida por el usuario. Las medidas van de 0 a 1, así vale para cualquier pantalla.
struct WindowZone: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var x: Double
    /// Distancia desde arriba.
    var y: Double
    var width: Double
    var height: Double
    var screens = ZoneScreens.all
    var shortcut: Shortcut?

    /// Zonas de ejemplo para no empezar desde cero.
    static let templates = [
        WindowZone(name: "Tercio izquierdo", x: 0, y: 0, width: 1 / 3, height: 1),
        WindowZone(name: "Tercio central", x: 1 / 3, y: 0, width: 1 / 3, height: 1),
        WindowZone(name: "Tercio derecho", x: 2 / 3, y: 0, width: 1 / 3, height: 1),
        WindowZone(name: "Dos tercios a la izquierda", x: 0, y: 0, width: 2 / 3, height: 1),
        WindowZone(name: "Dos tercios a la derecha", x: 1 / 3, y: 0, width: 2 / 3, height: 1),
        WindowZone(name: "Tercio superior", x: 0, y: 0, width: 1, height: 1 / 3),
        WindowZone(name: "Tercio inferior", x: 0, y: 2 / 3, width: 1, height: 1 / 3)
    ]

    /// Dice si es una zona con tamaño que no se sale de la pantalla. El margen es por los decimales de 1/3 + 2/3.
    var isValid: Bool {
        width > 0 && height > 0 && x + width <= 1.001 && y + height <= 1.001
    }

    func frame(in area: CGRect) -> CGRect {
        CGRect(
            x: (area.minX + x * area.width).rounded(),
            y: (area.maxY - (y + height) * area.height).rounded(),
            width: (width * area.width).rounded(),
            height: (height * area.height).rounded()
        )
    }

    /// Bordes de la pantalla que toca la zona.
    var edges: ScreenEdges {
        var edges: ScreenEdges = []
        if x < 0.001 { edges.insert(.left) }
        if y < 0.001 { edges.insert(.top) }
        if x + width > 0.999 { edges.insert(.right) }
        if y + height > 0.999 { edges.insert(.bottom) }
        return edges
    }

    /// Lee una medida escrita como decimal (0.4), porcentaje (25%) o fracción (1/3). Da nil si no está entre 0 y 1.
    static func value(from text: String) -> Double? {
        let text = text.replacingOccurrences(of: ",", with: ".").replacingOccurrences(of: " ", with: "")
        let value: Double?
        if text.hasSuffix("%") {
            value = Double(text.dropLast()).map { $0 / 100 }
        } else if text.contains("/") {
            let parts = text.split(separator: "/", omittingEmptySubsequences: false).map { Double($0) }
            guard parts.count == 2, let top = parts[0], let bottom = parts[1], bottom != 0 else { return nil }
            value = top / bottom
        } else {
            value = Double(text)
        }
        guard let value, (0...1).contains(value) else { return nil }
        return value
    }

    /// Escribe una medida para poder editarla. Los tercios como fracción, porque en decimal perderían precisión.
    static func text(from value: Double) -> String {
        for (text, fraction) in [("1/3", 1.0 / 3), ("2/3", 2.0 / 3)] where abs(value - fraction) < 0.0001 {
            return text
        }
        return (value * 100).formatted(.number.precision(.fractionLength(0...2)).grouping(.never)) + "%"
    }
}

/// Pantallas donde funciona una zona, según su forma.
enum ZoneScreens: String, Codable, CaseIterable {
    case all, normal, ultrawide, vertical

    var name: String {
        switch self {
        case .all: "Todas"
        case .normal: "Horizontales normales"
        case .ultrawide: "Ultrapanorámicas"
        case .vertical: "Verticales"
        }
    }

    func includes(_ size: CGSize) -> Bool {
        let ratio = size.width / size.height
        return switch self {
        case .all: true
        case .normal: ratio >= 1 && ratio < 2
        case .ultrawide: ratio >= 2
        case .vertical: ratio < 1
        }
    }
}
