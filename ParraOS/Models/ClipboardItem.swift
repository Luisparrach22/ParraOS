import Foundation

/// Algo que se ha copiado: un texto, una imagen o archivos del Finder.
struct ClipboardItem: Identifiable, Codable {
    enum Kind: String, Codable {
        case text, image, files
    }

    var id = UUID()
    let kind: Kind
    /// El texto copiado, los nombres de los archivos o el tamaño de la imagen.
    let text: String
    /// El mismo texto con formato (RTF y HTML). La clave es el tipo del portapapeles.
    var formats: [String: Data] = [:]
    var filePaths: [String] = []
    /// Imagen en PNG.
    var image: Data?

    /// App y ventana de donde se copió, para poder buscar por ellas.
    var appName: String?
    var windowTitle: String?

    // La imagen se queda fuera del archivo del historial: ClipboardStore la guarda aparte.
    private enum CodingKeys: CodingKey {
        case id, kind, text, formats, filePaths, appName, windowTitle
    }

    func hasSameContent(as other: ClipboardItem) -> Bool {
        kind == other.kind && text == other.text && filePaths == other.filePaths && image == other.image
    }

    /// Busca en el contenido, la app y la ventana, sin distinguir mayúsculas ni tildes.
    func matches(_ query: String) -> Bool {
        // De los textos enormes solo se mira el principio, para que buscar sea inmediato.
        [String(text.prefix(20_000)), appName ?? "", windowTitle ?? ""].contains {
            $0.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }
}
