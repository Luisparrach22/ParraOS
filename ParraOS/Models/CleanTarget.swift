/// Carpeta o archivos que se pueden limpiar. La ruta puede llevar ~ y *.
struct CleanTarget: Codable, Identifiable {
    let name: String
    let path: String
    let category: CleanCategory

    var id: String { path }

    /// Los que vienen con la app. macOS y las apps vuelven a crear estos archivos cuando los necesitan.
    static let builtIn = [
        CleanTarget(name: "Cachés de las apps", path: "~/Library/Caches", category: .caches),
        CleanTarget(name: "Registros de las apps", path: "~/Library/Logs", category: .logs)
    ]
}

enum CleanCategory: String, Codable, CaseIterable {
    case caches, logs, development, other

    var name: String {
        switch self {
        case .caches: "Cachés"
        case .logs: "Registros"
        case .development: "Desarrollo"
        case .other: "Otros"
        }
    }
}
