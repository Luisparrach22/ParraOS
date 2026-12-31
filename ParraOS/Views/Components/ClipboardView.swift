import SwiftUI

/// Lista de lo último que se ha copiado. Al pulsar un elemento se vuelve a copiar.
struct ClipboardView: View {
    let clipboard: ClipboardHistory

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Portapapeles")
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Borrar", action: clipboard.clear)
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .disabled(clipboard.items.isEmpty)
            }

            if clipboard.needsPermission {
                Text("Para guardar lo que copias, permite a ParraOS pegar desde otras apps en Ajustes del Sistema → Privacidad y seguridad.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if clipboard.items.isEmpty {
                Text("Lo que copies aparecerá aquí")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            if !clipboard.items.isEmpty {
                ScrollView {
                    // Lazy: solo crea las filas que se ven, aunque haya cientos guardadas.
                    LazyVStack(spacing: 2) {
                        ForEach(clipboard.items) { item in
                            ClipboardRow(item: item, isCurrent: item.id == clipboard.items.first?.id) {
                                clipboard.copy(item)
                            }
                        }
                    }
                }
                // Hasta 5 filas a la vista; el resto, con scroll.
                .frame(height: CGFloat(min(clipboard.items.count, 5)) * 26)
            }
        }
    }
}

/// Fila del historial. El elemento más reciente lleva una marca.
private struct ClipboardRow: View {
    let item: ClipboardItem
    let isCurrent: Bool
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack {
                if item.kind != .text {
                    Image(systemName: item.kind == .image ? "photo" : "doc")
                        .foregroundStyle(.secondary)
                }
                // Solo se pinta el principio: con textos muy largos la lista iría lenta.
                Text(item.text.prefix(100).trimmingCharacters(in: .whitespacesAndNewlines))
                    .lineLimit(1)
                Spacer()
                if isCurrent {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.secondary)
                } else if isHovering {
                    Image(systemName: "doc.on.doc")
                        .foregroundStyle(.secondary)
                }
            }
            .font(.system(size: 12))
            .padding(.horizontal, 6)
            .frame(height: 24)
            .background(isHovering ? Color.primary.opacity(0.1) : .clear, in: RoundedRectangle(cornerRadius: 5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .help(String(item.text.prefix(500)))
    }
}
