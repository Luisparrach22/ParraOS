import AppKit

/// Ventana que se ve en pantalla. Se lee del servidor de ventanas de macOS: es rápido, no necesita permisos
/// y no hay que preguntar a cada app, así que una app colgada no lo frena.
struct WindowInfo {
    let id: CGWindowID
    let pid: pid_t
    /// En coordenadas de AppKit, con la Y hacia arriba.
    let frame: CGRect

    /// Ventanas normales que se ven ahora, de delante a atrás.
    static func visible() -> [WindowInfo] {
        read(.optionOnScreenOnly)
    }

    /// Todas las ventanas normales, también las que están en otros escritorios.
    static func all() -> [WindowInfo] {
        read(.optionAll)
    }

    private static func read(_ option: CGWindowListOption) -> [WindowInfo] {
        let list = CGWindowListCopyWindowInfo([option, .excludeDesktopElements], kCGNullWindowID) as? [[CFString: Any]] ?? []
        return list.compactMap(WindowInfo.init)
    }

    /// Marco actual de la ventana, o nil si ya no existe.
    func currentFrame() -> CGRect? {
        // Este método pide los identificadores como si fueran punteros.
        let ids = [UnsafeRawPointer(bitPattern: UInt(id))]
        let array = ids.withUnsafeBufferPointer { CFArrayCreate(nil, UnsafeMutablePointer(mutating: $0.baseAddress), 1, nil) }
        let list = CGWindowListCreateDescriptionFromArray(array) as? [[CFString: Any]]
        return list?.first.flatMap(WindowInfo.init)?.frame
    }

    /// Accesibilidad y el servidor de ventanas cuentan la Y desde arriba de la pantalla principal y AppKit desde abajo.
    /// Sirve en los dos sentidos.
    static func flipped(_ frame: CGRect, mainScreenHeight: CGFloat = NSScreen.screens[0].frame.height) -> CGRect {
        CGRect(x: frame.minX, y: mainScreenHeight - frame.maxY, width: frame.width, height: frame.height)
    }
}

private extension WindowInfo {
    /// La capa 0 es la de las ventanas normales: fuera quedan los menús, el Dock y los paneles.
    init?(_ info: [CFString: Any]) {
        guard info[kCGWindowLayer] as? Int == 0,
              let id = info[kCGWindowNumber] as? CGWindowID,
              let pid = info[kCGWindowOwnerPID] as? pid_t,
              let bounds = info[kCGWindowBounds] as? NSDictionary,
              let frame = CGRect(dictionaryRepresentation: bounds),
              // Más pequeñas son iconos y ventanas auxiliares de las apps.
              frame.width >= 100, frame.height >= 100
        else { return nil }
        self.init(id: id, pid: pid, frame: Self.flipped(frame))
    }
}
