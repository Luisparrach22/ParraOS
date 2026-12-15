import Foundation

/// Envía órdenes a la app Música con AppleScript: anterior, reproducir/pausar y siguiente.
enum MusicController {
    static func previousTrack() {
        run("previous track")
    }

    static func playPause() {
        run("playpause")
    }

    static func nextTrack() {
        run("next track")
    }

    private static func run(_ command: String) {
        let script = NSAppleScript(source: "tell application \"Music\" to \(command)")
        var error: NSDictionary?
        script?.executeAndReturnError(&error)
    }
}
