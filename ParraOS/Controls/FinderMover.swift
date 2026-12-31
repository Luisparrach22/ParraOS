import AppKit
import Observation
import SwiftUI

/// Mueve los archivos seleccionados en el Finder a la carpeta que se elija, con un panel que enseña el progreso.
@MainActor
@Observable
final class FinderMover {
    private(set) var isMoving = false
    private(set) var currentName = ""
    private(set) var done = 0
    private(set) var total = 0
    private(set) var errors: [String] = []
    @ObservationIgnored private let panel = FloatingPanel()

    // Los nombres se piden como rutas, separados en una lista.
    @ObservationIgnored private let selectionScript = NSAppleScript(source: """
        tell application "Finder"
            set paths to {}
            repeat with selectedItem in (selection as alias list)
                set end of paths to POSIX path of selectedItem
            end repeat
            return paths
        end tell
        """)

    func start() {
        guard !isMoving, let files = readSelection() else { return }
        guard !files.isEmpty, let folder = chooseFolder(count: files.count) else { return }

        let moves = files.compactMap { prepare($0, folder: folder) }
        guard !moves.isEmpty else { return }
        Task { await run(moves) }
    }

    func close() {
        panel.orderOut(nil)
        panel.contentView = nil
    }

    /// Mueve los archivos uno a uno en segundo plano. Si uno falla, sigue con los demás.
    func run(_ moves: [FileMove]) async {
        isMoving = true
        done = 0
        total = moves.count
        errors = []
        showPanel()

        for move in moves {
            currentName = move.source.lastPathComponent
            do {
                try await Task.detached { try move.run() }.value
                done += 1
            } catch {
                errors.append(error.localizedDescription)
            }
        }
        isMoving = false

        // Si hay errores se queda abierto hasta que se cierre a mano.
        if errors.isEmpty {
            try? await Task.sleep(for: .seconds(3))
            if !isMoving {
                close()
            }
        }
    }

    /// Archivos seleccionados en el Finder, o nil si macOS no ha dado permiso para preguntarle.
    private func readSelection() -> [URL]? {
        var error: NSDictionary?
        guard let result = selectionScript?.executeAndReturnError(&error), error == nil else {
            NSApp.activate()
            let alert = NSAlert()
            alert.messageText = "No se ha podido leer la selección del Finder"
            alert.informativeText = "Activa el Finder para ParraOS en Ajustes del Sistema → Privacidad y seguridad → Automatización."
            alert.runModal()
            return nil
        }
        // Los índices de las listas de AppleScript empiezan en 1.
        return (0..<result.numberOfItems).compactMap { index in
            result.atIndex(index + 1)?.stringValue.map { URL(fileURLWithPath: $0) }
        }
    }

    private func chooseFolder(count: Int) -> URL? {
        NSApp.activate()
        let openPanel = NSOpenPanel()
        openPanel.canChooseFiles = false
        openPanel.canChooseDirectories = true
        openPanel.canCreateDirectories = true
        openPanel.message = count == 1 ? "Elige dónde mover el archivo" : "Elige dónde mover los \(count) archivos"
        openPanel.prompt = "Mover aquí"
        return openPanel.runModal() == .OK ? openPanel.url : nil
    }

    /// Decide el destino de un archivo. Si ya hay otro con ese nombre pregunta qué hacer; con nil no se mueve.
    private func prepare(_ file: URL, folder: URL) -> FileMove? {
        // Ya está en esa carpeta.
        guard file.deletingLastPathComponent().path != folder.path else { return nil }
        let destination = folder.appending(path: file.lastPathComponent)
        guard FileManager.default.fileExists(atPath: destination.path) else {
            return FileMove(source: file, destination: destination)
        }

        let alert = NSAlert()
        alert.messageText = "Ya existe «\(file.lastPathComponent)» en «\(folder.lastPathComponent)»"
        alert.informativeText = "Si lo reemplazas, el que había va a la Papelera."
        alert.addButton(withTitle: "Conservar los dos")
        alert.addButton(withTitle: "Reemplazar")
        alert.addButton(withTitle: "Omitir")

        switch alert.runModal() {
        case .alertFirstButtonReturn: return FileMove(source: file, destination: FileMove.freeName(for: destination))
        case .alertSecondButtonReturn: return FileMove(source: file, destination: destination, replaces: true)
        default: return nil
        }
    }

    /// Arriba a la derecha y sin quitar el teclado a la app que se está usando.
    private func showPanel() {
        guard let area = NSScreen.main?.visibleFrame else { return }
        let size = FileMoveView.size
        panel.contentView = NSHostingView(rootView: FileMoveView(mover: self))
        panel.setFrame(NSRect(x: area.maxX - size.width - 12, y: area.maxY - size.height - 12, width: size.width, height: size.height), display: true)
        panel.orderFrontRegardless()
    }
}
