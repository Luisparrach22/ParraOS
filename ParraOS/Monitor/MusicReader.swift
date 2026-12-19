import AppKit

/// Sabe qué canción suena en la app Música (Apple Music).
/// En vez de preguntar cada segundo, escucha el aviso que Música envía al cambiar de canción,
/// pausar o reanudar, así no gasta nada mientras no cambia. AppleScript solo se usa al arrancar
/// (por si ya sonaba algo) y para pedir la carátula, una vez por canción.
/// Desde macOS 15.4 no se puede leer la música de cualquier app, pero Música sí se deja consultar.
final class MusicReader {
    private var nowPlaying: NowPlaying?

    // Devuelve una lista con el estado, el título y el artista de la canción.
    private let trackScript = NSAppleScript(source: """
        tell application "Music"
            if player state is stopped then return {"stopped", "", ""}
            return {player state as text, name of current track, artist of current track}
        end tell
        """)

    private let artworkScript = NSAppleScript(source: """
        tell application "Music" to get raw data of artwork 1 of current track
        """)

    init() {
        // Música publica este aviso para cualquier app que quiera escucharlo; no necesita permiso.
        let notificationName = Notification.Name("com.apple.Music.playerInfo")
        DistributedNotificationCenter.default().addObserver(forName: notificationName, object: nil, queue: .main) { [weak self] notification in
            self?.playerInfoChanged(notification.userInfo ?? [:])
        }
        readCurrentTrack()
    }

    /// Devuelve la canción actual, o nil si Música está cerrada o parada.
    func read() -> NowPlaying? {
        // Al cerrar Música no llega ningún aviso, por eso se comprueba que siga abierta.
        guard isMusicRunning() else {
            nowPlaying = nil
            return nil
        }
        return nowPlaying
    }

    /// Actualiza la canción con los datos que trae el aviso de Música.
    private func playerInfoChanged(_ info: [AnyHashable: Any]) {
        let state = info["Player State"] as? String ?? "Stopped"
        guard state != "Stopped" else {
            nowPlaying = nil
            return
        }
        update(title: info["Name"] as? String ?? "", artist: info["Artist"] as? String ?? "", isPlaying: state == "Playing")
    }

    /// Pregunta a Música qué suena. Solo hace falta al arrancar, porque el aviso llega al cambiar algo.
    private func readCurrentTrack() {
        // Si Música está cerrada no se le pregunta nada: "tell application" la abriría.
        guard isMusicRunning(), let result = run(trackScript) else { return }

        // Los índices de las listas de AppleScript empiezan en 1.
        let state = result.atIndex(1)?.stringValue ?? "stopped"
        guard state != "stopped" else { return }
        update(title: result.atIndex(2)?.stringValue ?? "", artist: result.atIndex(3)?.stringValue ?? "", isPlaying: state == "playing")
    }

    /// Guarda la canción. La carátula solo se pide si ha cambiado de canción, porque son bastantes datos.
    private func update(title: String, artist: String, isPlaying: Bool) {
        var artwork = nowPlaying?.artwork
        if title != nowPlaying?.title || artist != nowPlaying?.artist {
            artwork = nil
            if let artworkData = run(artworkScript)?.data {
                artwork = NSImage(data: artworkData)
            }
        }
        nowPlaying = NowPlaying(title: title, artist: artist, isPlaying: isPlaying, artwork: artwork)
    }

    private func isMusicRunning() -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Music").isEmpty
    }

    /// Ejecuta un script y devuelve su resultado, o nil si ha fallado (por ejemplo, sin permiso).
    private func run(_ script: NSAppleScript?) -> NSAppleEventDescriptor? {
        var error: NSDictionary?
        // Si hay error el resultado no es válido, por eso se comprueba el error antes de usarlo.
        guard let result = script?.executeAndReturnError(&error), error == nil else { return nil }
        return result
    }
}
