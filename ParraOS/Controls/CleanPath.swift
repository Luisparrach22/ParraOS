import Foundation

/// Comprueba las rutas de la limpieza de disco y busca los archivos que hay en ellas.
/// Un fallo aquí borraría archivos importantes: cualquier cambio tiene que pasar los tests de CleanPathTests.
enum CleanPath {
    /// Carpetas del sistema que no se pueden limpiar, ni ellas ni lo que tienen dentro. /tmp es un enlace a /private.
    private static let blockedFolders = ["system", "bin", "sbin", "usr", "etc", "var", "private", "tmp"]
    /// Aquí hay datos importantes: solo se admiten rutas con 4 niveles o más, como /Users/ana/Library/Caches.
    private static let restrictedFolders = ["library", "applications", "users", "volumes"]

    /// Explica por qué no se puede usar la ruta, o devuelve nil si es válida.
    static func problem(in path: String) -> String? {
        guard path.hasPrefix("/") || path.hasPrefix("~/") else { return "La ruta tiene que empezar por / o por ~/" }
        guard !path.contains("**") else { return "No se puede usar **" }

        var components = components(of: path)
        guard !components.contains("."), !components.contains("..") else { return "La ruta no puede llevar . ni .." }
        // "carpeta/*" es lo mismo que "carpeta": las dos limpian todo lo que tiene dentro.
        if components.last == "*" {
            components.removeLast()
        }

        // El disco no distingue mayúsculas: /system y /System son la misma carpeta.
        guard let first = components.first?.lowercased(), !first.contains("*"), !blockedFolders.contains(first) else {
            return "Es una carpeta protegida del sistema"
        }
        if restrictedFolders.contains(first), components.count < 4 {
            return "Es una carpeta demasiado general: elige una más concreta"
        }
        return nil
    }

    /// Archivos y carpetas que se borrarían. De una carpeta se limpia lo que tiene dentro, no la carpeta.
    /// Da error si alguna carpeta no se puede leer.
    static func items(in path: String) throws -> [URL] {
        guard problem(in: path) == nil else { return [] }
        let components = components(of: path)

        var urls = [URL(fileURLWithPath: "/")]
        for component in components {
            if component.contains("*") {
                urls = try urls.filter(isFolder).flatMap { try contents(of: $0, matching: component) }
            } else {
                urls = urls.map { $0.appending(path: component) }
            }
        }
        urls = urls.filter(isAllowed)

        if components.last?.contains("*") == false {
            // Ruta sin * al final: si es una carpeta, su contenido, y si es un archivo, él mismo.
            urls = try urls.flatMap { isFolder($0) ? try contents(of: $0, matching: "*") : [$0] }
        }
        // Lo de Apple no se toca: macOS protege buena parte y el resto lo gestiona él.
        return urls.filter { !$0.lastPathComponent.hasPrefix("com.apple.") }
    }

    private static func components(of path: String) -> [String] {
        let fullPath = path.hasPrefix("~/") ? NSHomeDirectory() + path.dropFirst() : path
        return fullPath.split(separator: "/").map(String.init)
    }

    /// Repite la comprobación con la ruta real, porque un enlace por el camino puede llevar a otra carpeta.
    /// También descarta lo que no existe.
    private static func isAllowed(_ url: URL) -> Bool {
        // realpath sigue todos los enlaces. resolvingSymlinksInPath no vale: convierte /private/etc en /etc.
        guard (try? url.checkResourceIsReachable()) == true,
              let folder = realpath(url.deletingLastPathComponent().path, nil)
        else { return false }
        defer { free(folder) }
        return problem(in: String(cString: folder) + "/" + url.lastPathComponent) == nil
    }

    /// Un enlace a una carpeta no cuenta como carpeta: se borraría el enlace, no lo que hay al otro lado.
    private static func isFolder(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
    }

    /// Contenido de la carpeta cuyo nombre encaja. Como en la terminal, * no incluye los archivos ocultos.
    private static func contents(of folder: URL, matching pattern: String) throws -> [URL] {
        // En la ruta solo es especial el *: el resto de comodines de fnmatch se buscan tal cual.
        var pattern = pattern
        for character in ["\\", "?", "["] {
            pattern = pattern.replacingOccurrences(of: character, with: "\\" + character)
        }
        return try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey])
            .filter { fnmatch(pattern, $0.lastPathComponent, FNM_PERIOD) == 0 }
    }
}
