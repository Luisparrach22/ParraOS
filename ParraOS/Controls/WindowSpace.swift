import Foundation

/// Cálculos con los marcos de las ventanas de una pantalla. No mueve nada.
enum WindowSpace {
    /// El hueco libre más grande que contiene el punto, o nil si no queda sitio para una ventana.
    /// Las ventanas tienen que venir de delante a atrás.
    static func free(at point: CGPoint, in area: CGRect, windows: [CGRect]) -> CGRect? {
        // Las que están bajo el cursor no cuentan, y tampoco las que quedan detrás de otra ya contada.
        var obstacles: [CGRect] = []
        for window in windows where !window.contains(point) && !obstacles.contains(where: { overlap($0, window) }) {
            obstacles.append(window)
        }

        // El hueco empieza y acaba en el borde del área o en el de alguna ventana: se prueban todos los anchos
        // posibles y para cada uno se busca hasta dónde llega de alto.
        let lefts = [area.minX] + obstacles.map(\.maxX).filter { $0 > area.minX && $0 <= point.x }
        let rights = [area.maxX] + obstacles.map(\.minX).filter { $0 < area.maxX && $0 >= point.x }
        var best = CGRect.zero
        for left in lefts {
            for right in rights {
                let column = obstacles.filter { $0.minX < right - margin && $0.maxX > left + margin }
                // Si alguna está a la altura del cursor, este ancho no vale.
                guard !column.contains(where: { $0.minY <= point.y && $0.maxY >= point.y }) else { continue }
                let bottom = column.map(\.maxY).filter { $0 < point.y }.max() ?? area.minY
                let top = column.map(\.minY).filter { $0 > point.y }.min() ?? area.maxY
                let space = CGRect(x: left, y: max(bottom, area.minY), width: right - left, height: min(top, area.maxY) - max(bottom, area.minY))
                if space.width * space.height > best.width * best.height {
                    best = space
                }
            }
        }
        return best.width >= 150 && best.height >= 100 ? best : nil
    }

    /// Sitios donde ya hay ventanas colocadas, de izquierda a derecha y de arriba abajo.
    /// Se considera colocada la que toca dos bordes o más sin llenar la pantalla.
    static func placed(in area: CGRect, windows: [CGRect]) -> [CGRect] {
        var frames: [CGRect] = []
        for window in windows where !window.isClose(to: area, margin: margin) {
            let edges = [
                abs(window.minX - area.minX), abs(window.maxX - area.maxX),
                abs(window.minY - area.minY), abs(window.maxY - area.maxY)
            ].filter { $0 <= margin }
            if edges.count >= 2, !frames.contains(where: { $0.isClose(to: window, margin: margin) }) {
                frames.append(window)
            }
        }
        return frames.sorted { ($0.minX, -$0.maxY) < ($1.minX, -$1.maxY) }
    }

    /// Lo que queda al otro lado de una ventana que ocupa todo el alto y está pegada a la izquierda o a la derecha.
    static func rest(of window: CGRect, in area: CGRect) -> CGRect? {
        let isFullHeight = abs(window.minY - area.minY) <= margin && abs(window.maxY - area.maxY) <= margin
        let isAtLeft = abs(window.minX - area.minX) <= margin
        let isAtRight = abs(window.maxX - area.maxX) <= margin
        guard isFullHeight, isAtLeft != isAtRight else { return nil }

        let minX = isAtLeft ? window.maxX : area.minX
        let maxX = isAtLeft ? area.maxX : window.minX
        guard maxX - minX >= 150 else { return nil }
        return CGRect(x: minX, y: area.minY, width: maxX - minX, height: area.height)
    }

    /// Dice si las dos ventanas están pegadas una al lado de la otra.
    static func areSideBySide(_ left: CGRect, _ right: CGRect) -> Bool {
        let commonHeight = min(left.maxY, right.maxY) - max(left.minY, right.minY)
        return abs(left.maxX - right.minX) <= margin && commonHeight >= min(left.height, right.height) / 2
    }

    // Algunas apps dejan un hueco pequeño al colocarse.
    private static let margin: CGFloat = 10

    private static func overlap(_ first: CGRect, _ second: CGRect) -> Bool {
        let common = first.intersection(second)
        return common.width > margin && common.height > margin
    }
}
