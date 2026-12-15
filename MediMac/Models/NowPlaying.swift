import AppKit

/// Canción que está sonando en la app Música.
/// Es Equatable para poder comprobar si ha cambiado y no redibujar las vistas sin motivo.
struct NowPlaying: Equatable {
    var title: String
    var artist: String
    var isPlaying: Bool
    /// Carátula del disco, o nil si la canción no tiene.
    var artwork: NSImage?
}
