import Foundation

/// Algo que se ha copiado: un texto, una imagen o archivos del Finder.
struct ClipboardItem: Identifiable, Codable {
    enum Kind: String, Codable {
        case text, image, files
    }

    let id: UUID
    let kind: Kind
    /// El texto copiado, los nombres de los archivos o el tamaño de la imagen.
    let text: String
    /// El mismo texto con formato (RTF y HTML). La clave es el tipo del portapapeles.
    let formats: [String: Data]
    let filePaths: [String]
    /// Imagen en PNG.
    var image: Data?

    /// App y ventana de donde se copió, para poder buscar por ellas.
    let appName: String?
    let windowTitle: String?
    /// Todo lo que se puede buscar, ya en minúsculas y sin tildes: hacerlo en cada búsqueda sería lento.
    private let searchText: String

    init(
        id: UUID = UUID(), kind: Kind, text: String, formats: [String: Data] = [:], filePaths: [String] = [],
        image: Data? = nil, appName: String? = nil, windowTitle: String? = nil
    ) {
        self.id = id
        self.kind = kind
        self.text = text
        self.formats = formats
        self.filePaths = filePaths
        self.image = image
        self.appName = appName
        self.windowTitle = windowTitle
        // De los textos enormes solo se puede buscar en el principio.
        searchText = Self.simplified("\(text.prefix(20_000))\n\(appName ?? "")\n\(windowTitle ?? "")")
    }

    func hasSameContent(as other: ClipboardItem) -> Bool {
        kind == other.kind && text == other.text && filePaths == other.filePaths && image == other.image
    }

    /// Busca en el contenido, la app y la ventana, sin distinguir mayúsculas ni tildes.
    func matches(_ query: String) -> Bool {
        searchText.range(of: Self.simplified(query), options: .literal) != nil
    }

    private static func simplified(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    // MARK: - Guardado en el disco

    // La imagen se queda fuera del archivo del historial: ClipboardStore la guarda aparte.
    private enum CodingKeys: CodingKey {
        case id, kind, text, formats, filePaths, appName, windowTitle
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try values.decode(UUID.self, forKey: .id),
            kind: try values.decode(Kind.self, forKey: .kind),
            text: try values.decode(String.self, forKey: .text),
            formats: try values.decode([String: Data].self, forKey: .formats),
            filePaths: try values.decode([String].self, forKey: .filePaths),
            appName: try values.decodeIfPresent(String.self, forKey: .appName),
            windowTitle: try values.decodeIfPresent(String.self, forKey: .windowTitle)
        )
    }
}
