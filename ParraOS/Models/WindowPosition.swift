import Foundation

/// Sitios de la pantalla donde se puede colocar una ventana.
enum WindowPosition {
    case left, right, top, bottom, full, topLeft, topRight, bottomLeft, bottomRight, center, widescreen

    /// Marco que le toca a la ventana dentro del área libre de la pantalla.
    /// Las coordenadas son las de AppKit: la Y crece hacia arriba.
    func frame(for window: CGRect, in area: CGRect) -> CGRect {
        let width = area.width / 2
        let height = area.height / 2

        return switch self {
        case .left: CGRect(x: area.minX, y: area.minY, width: width, height: area.height)
        case .right: CGRect(x: area.midX, y: area.minY, width: width, height: area.height)
        case .top: CGRect(x: area.minX, y: area.midY, width: area.width, height: height)
        case .bottom: CGRect(x: area.minX, y: area.minY, width: area.width, height: height)
        case .full: area
        case .topLeft: CGRect(x: area.minX, y: area.midY, width: width, height: height)
        case .topRight: CGRect(x: area.midX, y: area.midY, width: width, height: height)
        case .bottomLeft: CGRect(x: area.minX, y: area.minY, width: width, height: height)
        case .bottomRight: CGRect(x: area.midX, y: area.minY, width: width, height: height)
        case .center: centered(window.size, in: area)
        case .widescreen: centered(widescreenSize(width: window.width, in: area), in: area)
        }
    }

    private func centered(_ size: CGSize, in area: CGRect) -> CGRect {
        CGRect(x: area.midX - size.width / 2, y: area.midY - size.height / 2, width: size.width, height: size.height)
    }

    /// Mantiene el ancho de la ventana y calcula el alto para que quede en 16:9, sin salirse de la pantalla.
    private func widescreenSize(width: CGFloat, in area: CGRect) -> CGSize {
        let width = min(width, area.width, area.height * 16 / 9)
        return CGSize(width: width, height: width * 9 / 16)
    }
}
