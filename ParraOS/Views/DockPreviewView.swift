import SwiftUI

/// Vista previa del Dock: nombre de la app y una miniatura por ventana. Al pulsar una se trae al frente.
struct DockPreviewView: View {
    let app: NSRunningApplication
    let windows: [DockWindow]
    let maxWidth: CGFloat
    let onSelect: (DockWindow) -> Void

    var body: some View {
        let cardWidth = DockWindowReader.thumbnailSize.width + 12
        let contentWidth = CGFloat(windows.count) * cardWidth

        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                if let icon = app.icon {
                    Image(nsImage: icon)
                        .resizable()
                        .frame(width: 18, height: 18)
                }
                Text(app.localizedName ?? "")
                    .font(.system(size: 12, weight: .semibold))
            }
            .padding(.leading, 6)

            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach(windows) { window in
                        DockWindowCard(window: window, appIcon: app.icon) {
                            onSelect(window)
                        }
                    }
                }
            }
            // Si hay tantas ventanas que no caben en la pantalla, se desplazan.
            .frame(width: min(contentWidth, maxWidth - 16))
        }
        .padding(8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(.white.opacity(0.15))
        }
    }
}

/// Miniatura de una ventana con su título debajo. Sin captura muestra el icono de la app.
private struct DockWindowCard: View {
    let window: DockWindow
    let appIcon: NSImage?
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Group {
                    if let image = window.image {
                        Image(nsImage: image)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    } else if let appIcon {
                        Image(nsImage: appIcon)
                            .resizable()
                            .frame(width: 64, height: 64)
                    }
                }
                .frame(width: DockWindowReader.thumbnailSize.width, height: DockWindowReader.thumbnailSize.height)

                Text(window.title.isEmpty ? "Sin título" : window.title)
                    .font(.system(size: 11))
                    .lineLimit(1)
                    .frame(width: DockWindowReader.thumbnailSize.width)
            }
            .padding(6)
            .background(isHovering ? Color.primary.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
    }
}
