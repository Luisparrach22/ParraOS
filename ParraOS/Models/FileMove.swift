import Foundation

/// Un archivo que hay que mover y el sitio donde va.
struct FileMove {
    let source: URL
    let destination: URL
    /// Si ya hay un archivo con ese nombre, lo manda a la Papelera.
    var replaces = false

    func run() throws {
        guard replaces else {
            // Si el destino existe da error: nunca lo sobrescribe.
            try FileManager.default.moveItem(at: source, to: destination)
            return
        }
        // Primero se trae el nuevo con otro nombre: si algo falla, el que había sigue en su sitio.
        let temporary = Self.freeName(for: destination)
        try FileManager.default.moveItem(at: source, to: temporary)
        try FileManager.default.trashItem(at: destination, resultingItemURL: nil)
        try FileManager.default.moveItem(at: temporary, to: destination)
    }

    /// Nombre que no está usado, por ejemplo "foto 2.jpg" si ya existe "foto.jpg".
    static func freeName(for url: URL) -> URL {
        let folder = url.deletingLastPathComponent()
        let name = url.deletingPathExtension().lastPathComponent
        let fileExtension = url.pathExtension.isEmpty ? "" : "." + url.pathExtension

        var freeURL = url
        var number = 2
        while FileManager.default.fileExists(atPath: freeURL.path) {
            freeURL = folder.appending(path: "\(name) \(number)\(fileExtension)")
            number += 1
        }
        return freeURL
    }
}
