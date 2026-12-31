import SwiftUI

/// Panel con el progreso de los archivos que se están moviendo.
struct FileMoveView: View {
    static let size = CGSize(width: 300, height: 110)

    let mover: FinderMover

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if mover.isMoving {
                Text("Moviendo \(mover.done + mover.errors.count + 1) de \(mover.total)")
                    .font(.headline)
                if mover.total > 1 {
                    ProgressView(value: Double(mover.done + mover.errors.count), total: Double(mover.total))
                } else {
                    // Con un solo archivo no se sabe cuánto lleva: la barra solo indica que sigue trabajando.
                    ProgressView()
                        .progressViewStyle(.linear)
                }
                Text(mover.currentName)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            } else {
                Text(mover.done == 1 ? "1 archivo movido" : "\(mover.done) archivos movidos")
                    .font(.headline)
                if !mover.errors.isEmpty {
                    HStack {
                        Text(mover.errors.joined(separator: "\n"))
                            .font(.caption)
                            .foregroundStyle(Color.appRed)
                            .lineLimit(3)
                            .help(mover.errors.joined(separator: "\n"))
                        Spacer()
                        Button("Cerrar", action: mover.close)
                    }
                }
            }
        }
        .padding(16)
        .frame(width: Self.size.width, height: Self.size.height, alignment: .leading)
        .foregroundStyle(Color.primary, Color.primary.opacity(0.75), Color.primary.opacity(0.5))
        .panelBackground()
    }
}
