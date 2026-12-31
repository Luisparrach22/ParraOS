import Foundation

/// Bordes de la pantalla. Dos a la vez forman una esquina.
struct ScreenEdges: OptionSet {
    let rawValue: Int

    static let left = ScreenEdges(rawValue: 1)
    static let right = ScreenEdges(rawValue: 2)
    static let top = ScreenEdges(rawValue: 4)
    static let bottom = ScreenEdges(rawValue: 8)

    init(rawValue: Int) {
        self.rawValue = rawValue
    }

    /// Bordes que está tocando el cursor. Cerca del final de un borde cuenta como esquina, para no tener que apuntar tanto.
    init(at point: CGPoint, in screen: CGRect) {
        let margin: CGFloat = 5
        let corner: CGFloat = 100
        let isAtSide = point.x <= screen.minX + margin || point.x >= screen.maxX - margin
        let isAtEnd = point.y <= screen.minY + margin || point.y >= screen.maxY - margin
        self = []
        guard isAtSide || isAtEnd else { return }

        let horizontal = isAtSide ? margin : corner
        let vertical = isAtEnd ? margin : corner
        if point.x <= screen.minX + horizontal { insert(.left) }
        if point.x >= screen.maxX - horizontal { insert(.right) }
        if point.y <= screen.minY + vertical { insert(.bottom) }
        if point.y >= screen.maxY - vertical { insert(.top) }
    }

    var isCorner: Bool {
        [[.left, .top], [.right, .top], [.left, .bottom], [.right, .bottom]].contains(self)
    }

    /// La mitad o el cuarto de la pantalla que corresponde a estos bordes.
    var position: WindowPosition? {
        switch self {
        case .left: .left
        case .right: .right
        case .top: .top
        case .bottom: .bottom
        case [.left, .top]: .topLeft
        case [.right, .top]: .topRight
        case [.left, .bottom]: .bottomLeft
        case [.right, .bottom]: .bottomRight
        default: nil
        }
    }
}
