import AppKit

/// Lee la canción que suena en la app Música (Apple Music) mediante AppleScript.
/// Desde macOS 15.4 no se puede leer la música de cualquier app, pero Música sí se deja consultar.
/// La primera vez macOS pide permiso para que MediMac controle Música.
final class MusicReader {
    // Devuelve una lista con el estado, el título, el artista y el identificador de la canción.
    private let trackScript = NSAppleScript(source: """
        tell application "Music"
            if player state is stopped then return {"stopped", "", "", ""}
            return {player state as text, name of current track, artist of current track, persistent ID of current track}
        end tell
        """)

    private let artworkScript = NSAppleScript(source: """
        tell application "Music" to get raw data of artwork 1 of current track
        """)

    // La carátula solo se pide cuando cambia la canción, porque son bastantes datos.
    private var lastTrackID = ""
    private var lastArtwork: NSImage?

    /// Devuelve la canción actual, o nil si Música está cerrada, parada o no hay permiso.
    func read() -> NowPlaying? {
        // Si Música está cerrada no se le pregunta nada: "tell application" la abriría.
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Music").isEmpty else { return nil }
        guard let result = run(trackScript), result.atIndex(1)?.stringValue != "stopped" else { return nil }

        // Los índices de las listas de AppleScript empiezan en 1.
        let trackID = result.atIndex(4)?.stringValue ?? ""
        if trackID != lastTrackID {
            lastTrackID = trackID
            lastArtwork = nil
            if let artworkData = run(artworkScript)?.data {
                lastArtwork = NSImage(data: artworkData)
            }
        }

        return NowPlaying(
            title: result.atIndex(2)?.stringValue ?? "",
            artist: result.atIndex(3)?.stringValue ?? "",
            isPlaying: result.atIndex(1)?.stringValue == "playing",
            artwork: lastArtwork
        )
    }

    /// Ejecuta un script y devuelve su resultado, o nil si ha fallado (por ejemplo, sin permiso).
    private func run(_ script: NSAppleScript?) -> NSAppleEventDescriptor? {
        var error: NSDictionary?
        // Si hay error el resultado no es válido, por eso se comprueba el error antes de usarlo.
        guard let result = script?.executeAndReturnError(&error), error == nil else { return nil }
        return result
    }
}
