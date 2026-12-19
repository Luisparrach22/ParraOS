import SwiftUI

/// Canción que suena en Música, con los botones anterior, reproducir/pausar y siguiente.
struct MusicView: View {
    let nowPlaying: NowPlaying

    var body: some View {
        HStack(spacing: 10) {
            ArtworkView(image: nowPlaying.artwork, size: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(nowPlaying.title)
                    .fontWeight(.semibold)
                Text(nowPlaying.artist)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)

            Spacer()

            HStack(spacing: 14) {
                Button(action: MusicController.previousTrack) {
                    Image(systemName: "backward.fill")
                }
                Button(action: MusicController.playPause) {
                    Image(systemName: nowPlaying.isPlaying ? "pause.fill" : "play.fill")
                }
                Button(action: MusicController.nextTrack) {
                    Image(systemName: "forward.fill")
                }
            }
            .buttonStyle(.plain)
            .font(.system(size: 15))
        }
    }
}
