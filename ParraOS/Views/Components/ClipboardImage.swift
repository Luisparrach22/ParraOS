import ImageIO
import SwiftUI

/// Imagen copiada, reducida al tamaño en que se ve. Se prepara en segundo plano:
/// abrir entera una captura de pantalla para enseñar una miniatura gastaría mucha memoria.
struct ClipboardImage: View {
    let item: ClipboardItem
    let size: CGFloat

    @State private var image: CGImage?

    var body: some View {
        Group {
            if let image {
                Image(decorative: image, scale: 2)
                    .resizable()
                    .scaledToFit()
            } else {
                Color.clear
            }
        }
        // Se repite si la vista pasa a enseñar otro elemento.
        .task(id: item.id) {
            let data = item.image
            // El doble de píxeles, por las pantallas Retina.
            let pixels = size * 2
            image = await Task.detached { Self.thumbnail(of: data, pixels: pixels) }.value
        }
    }

    private nonisolated static func thumbnail(of data: Data?, pixels: CGFloat) -> CGImage? {
        guard let data, let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: pixels
        ] as CFDictionary
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options)
    }
}
