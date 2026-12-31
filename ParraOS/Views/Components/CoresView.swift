import SwiftUI

/// Una barra vertical por núcleo de la CPU. Se pintan todas en un solo dibujo, que gasta menos que una vista por barra.
struct CoresView: View {
    /// Uso de cada núcleo, de 0 a 100.
    let usages: [Double]

    var body: some View {
        Canvas { context, size in
            let spacing: CGFloat = 4
            let count = CGFloat(usages.count)
            let width = (size.width - spacing * (count - 1)) / count

            for (index, usage) in usages.enumerated() {
                let x = CGFloat(index) * (width + spacing)
                let height = max(size.height * usage / 100, 2)
                let background = CGRect(x: x, y: 0, width: width, height: size.height)
                let bar = CGRect(x: x, y: size.height - height, width: width, height: height)

                context.fill(Path(roundedRect: background, cornerRadius: 2), with: .color(.primary.opacity(0.1)))
                context.fill(Path(roundedRect: bar, cornerRadius: 2), with: .color(.usage(usage)))
            }
        }
        .frame(height: 20)
        .help("Uso de cada núcleo de la CPU")
    }
}
