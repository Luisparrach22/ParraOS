import AppKit

/// Canción que está sonando en la app Música.
struct NowPlaying {
    var title: String
    var artist: String
    var isPlaying: Bool
    /// Carátula del disco, o nil si la canción no tiene.
    var artwork: NSImage?
}
