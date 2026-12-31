import Foundation

/// Distribución de ventanas guardada por el usuario, para volver a colocarlas todas a la vez.
struct WindowLayout: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    /// De delante a atrás.
    let windows: [LayoutWindow]
    var shortcut: Shortcut?

    /// Nombres de sus apps sin repetir, por ejemplo "Safari, Notas".
    var appNames: String {
        var names: [String] = []
        for window in windows where !names.contains(window.zone.name) {
            names.append(window.zone.name)
        }
        return names.joined(separator: ", ")
    }

    /// Sitios de las ventanas de cada app.
    var windowsByApp: [String: [LayoutWindow]] {
        Dictionary(grouping: windows, by: \.app)
    }
}

/// Sitio de una ventana en una distribución.
struct LayoutWindow: Codable, Equatable {
    /// Identificador de la app, por ejemplo "com.apple.Safari".
    let app: String
    let screen: String
    /// Lleva el nombre de la app y sus medidas de 0 a 1, así sigue valiendo si cambia la resolución.
    let zone: WindowZone

    init(app: String, appName: String, frame: CGRect, screen: LayoutScreen) {
        self.app = app
        self.screen = screen.name
        let area = screen.area
        zone = WindowZone(
            name: appName,
            x: (frame.minX - area.minX) / area.width,
            y: (area.maxY - frame.maxY) / area.height,
            width: frame.width / area.width,
            height: frame.height / area.height
        )
    }

    /// Si su pantalla no está conectada se usa la principal, que es la primera.
    func frame(in screens: [LayoutScreen]) -> CGRect {
        let screen = screens.first { $0.name == self.screen } ?? screens[0]
        return zone.frame(in: screen.area)
    }
}

/// Pantalla conectada y la parte que pueden ocupar las ventanas, sin la barra de menú ni el Dock.
struct LayoutScreen {
    let name: String
    let frame: CGRect
    let area: CGRect
}
