import Foundation
import Observation

/// Lo que se ha encontrado en una de las rutas de la limpieza.
struct CleanResult {
    var items: [URL] = []
    var size: Int64 = 0
    /// Carpetas que macOS no ha dejado leer.
    var unreadable: [String] = []
}

/// Busca archivos que se pueden borrar y los mueve a la Papelera.
@MainActor
@Observable
final class DiskCleaner {
    static let customTargetsKey = "cleanTargets"

    /// Rutas que ha añadido el usuario.
    private(set) var customTargets: [CleanTarget] {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(customTargets), forKey: Self.customTargetsKey) }
    }
    /// Resultado del último análisis, por ruta.
    private(set) var results: [CleanTarget.ID: CleanResult] = [:]
    var selected: Set<CleanTarget.ID> = []
    private(set) var isWorking = false
    /// Archivos que no se han podido mover a la Papelera en la última limpieza.
    private(set) var failedItems: [String] = []

    @ObservationIgnored private let builtInTargets: [CleanTarget]
    @ObservationIgnored private let trash: @Sendable (URL) throws -> Void

    /// Los tests usan otras rutas y otra función para no tocar los archivos ni la Papelera del usuario.
    init(targets: [CleanTarget] = CleanTarget.builtIn, trash: @escaping @Sendable (URL) throws -> Void = { try FileManager.default.trashItem(at: $0, resultingItemURL: nil) }) {
        builtInTargets = targets
        self.trash = trash
        let data = UserDefaults.standard.data(forKey: Self.customTargetsKey) ?? Data()
        customTargets = (try? JSONDecoder().decode([CleanTarget].self, from: data)) ?? []
    }

    var targets: [CleanTarget] {
        builtInTargets + customTargets
    }

    var selectedSize: Int64 {
        selected.reduce(0) { $0 + (results[$1]?.size ?? 0) }
    }

    /// Devuelve el problema si la ruta no se puede añadir.
    func add(_ target: CleanTarget) -> String? {
        if let problem = CleanPath.problem(in: target.path) {
            return problem
        }
        guard !targets.contains(where: { $0.path == target.path }) else { return "Esa ruta ya está en la lista" }
        customTargets.append(target)
        return nil
    }

    func remove(_ target: CleanTarget) {
        customTargets.removeAll { $0.id == target.id }
        results[target.id] = nil
        selected.remove(target.id)
    }

    func analyze() async {
        isWorking = true
        failedItems = []
        await readSizes()
        isWorking = false
    }

    /// Mueve a la Papelera lo que se encontró en el análisis dentro de las rutas elegidas.
    func clean() async {
        isWorking = true
        let items = selected.flatMap { results[$0]?.items ?? [] }
        failedItems = await Task.detached { [trash] in
            items.filter { (try? trash($0)) == nil }.map(\.lastPathComponent)
        }.value
        selected = []
        await readSizes()
        isWorking = false
    }

    /// Una tarea en segundo plano por ruta, para que las lentas no hagan esperar a las demás.
    private func readSizes() async {
        results = await withTaskGroup(of: (CleanTarget.ID, CleanResult).self) { group in
            for target in targets {
                group.addTask { (target.id, Self.read(target.path)) }
            }
            var results: [CleanTarget.ID: CleanResult] = [:]
            for await (id, result) in group {
                results[id] = result
            }
            return results
        }
    }

    private nonisolated static func read(_ path: String) -> CleanResult {
        var result = CleanResult()
        do {
            result.items = try CleanPath.items(in: path)
        } catch {
            result.unreadable = [path]
        }
        for item in result.items {
            let (size, isComplete) = size(of: item)
            result.size += size
            if !isComplete {
                result.unreadable.append(item.lastPathComponent)
            }
        }
        return result
    }

    /// Lo que ocupa en el disco un archivo o una carpeta entera, y si se ha podido leer todo.
    private nonisolated static func size(of item: URL) -> (size: Int64, isComplete: Bool) {
        let keys: Set<URLResourceKey> = [.totalFileAllocatedSizeKey, .isDirectoryKey]
        let values = try? item.resourceValues(forKeys: keys)
        var size = Int64(values?.totalFileAllocatedSize ?? 0)
        var isComplete = true
        // Un archivo suelto o un enlace no tienen nada dentro.
        guard values?.isDirectory == true else { return (size, isComplete) }

        let files = FileManager.default.enumerator(at: item, includingPropertiesForKeys: Array(keys)) { _, _ in
            isComplete = false
            return true
        }
        while let file = files?.nextObject() as? URL {
            // Libera cada vuelta los objetos temporales: con miles de archivos ocuparían mucha memoria.
            autoreleasepool {
                size += Int64((try? file.resourceValues(forKeys: keys))?.totalFileAllocatedSize ?? 0)
            }
        }
        return (size, isComplete)
    }
}
