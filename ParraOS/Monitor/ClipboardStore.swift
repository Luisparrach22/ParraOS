import Foundation

/// Guarda el historial del portapapeles en el disco. Las imágenes van cada una en su archivo:
/// así, al copiar algo, solo se escribe lo nuevo y no el historial entero.
struct ClipboardStore {
    let folder: URL

    /// Carpeta de la app, dentro de Application Support.
    static let standard = ClipboardStore(folder: URL.applicationSupportDirectory.appending(path: "ParraOS/Portapapeles"))

    private var listFile: URL {
        folder.appending(path: "historial.json")
    }

    private func imageFile(_ id: UUID) -> URL {
        folder.appending(path: "\(id.uuidString).png")
    }

    func load() -> [ClipboardItem] {
        guard let data = try? Data(contentsOf: listFile), let items = try? JSONDecoder().decode([ClipboardItem].self, from: data) else { return [] }

        return items.compactMap { item in
            guard item.kind == .image else { return item }
            var item = item
            item.image = try? Data(contentsOf: imageFile(item.id))
            // Sin su archivo, la imagen no se puede recuperar.
            return item.image == nil ? nil : item
        }
    }

    func save(_ items: [ClipboardItem]) throws {
        // Solo el usuario puede entrar en la carpeta.
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])

        var imageFiles: Set<String> = []
        for item in items where item.kind == .image {
            let file = imageFile(item.id)
            imageFiles.insert(file.lastPathComponent)
            if !FileManager.default.fileExists(atPath: file.path) {
                try item.image?.write(to: file)
            }
        }
        try JSONEncoder().encode(items).write(to: listFile, options: .atomic)

        // Borra las imágenes que ya no están en el historial.
        for name in try FileManager.default.contentsOfDirectory(atPath: folder.path) where name.hasSuffix(".png") && !imageFiles.contains(name) {
            try FileManager.default.removeItem(at: folder.appending(path: name))
        }
    }

    func deleteAll() {
        try? FileManager.default.removeItem(at: folder)
    }
}
