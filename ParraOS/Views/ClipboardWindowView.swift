import SwiftUI

/// Contenido de la ventana del portapapeles: buscador, lista y vista previa del elemento elegido.
struct ClipboardWindowView: View {
    static let size = CGSize(width: 560, height: 420)

    @Bindable var selection: ClipboardSelection
    let paste: (ClipboardItem) -> Void

    @FocusState private var isSearchFocused: Bool

    var body: some View {
        // Se calcula una vez para no buscar varias veces en cada redibujado.
        let results = selection.results

        VStack(spacing: 10) {
            search

            if results.isEmpty {
                Text(selection.query.isEmpty ? "Lo que copies aparecerá aquí" : "No hay resultados")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                HStack(spacing: 10) {
                    list(results)
                    if selection.showsPreview, let item = selection.selectedItem {
                        ClipboardPreview(item: item)
                    }
                }
            }

            Text("↩ pegar   \(selection.clipboard.plainTextKey) texto plano   espacio vista previa   ⌫ borrar   ⌘F buscar")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(width: Self.size.width, height: Self.size.height)
        .foregroundStyle(Color.primary, Color.primary.opacity(0.75), Color.primary.opacity(0.5))
        .panelBackground()
    }

    private var search: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            // El campo solo existe mientras se busca: si no, macOS le daría el teclado al abrir la ventana
            // y las teclas de la lista se escribirían en él.
            if selection.isSearching {
                TextField("Buscar por contenido, app o ventana", text: $selection.query)
                    .textFieldStyle(.plain)
                    .focused($isSearchFocused)
                    .onAppear { isSearchFocused = true }
            } else {
                Text("Buscar por contenido, app o ventana")
                    .foregroundStyle(.tertiary)
                Spacer()
            }
        }
        .padding(8)
        .contentShape(Rectangle())
        .onTapGesture { selection.isSearching = true }
        .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }

    private func list(_ results: [ClipboardItem]) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(Array(results.enumerated()), id: \.element.id) { index, item in
                        ClipboardWindowRow(item: item, isSelected: index == selection.index)
                            .onTapGesture { paste(item) }
                    }
                }
            }
            // Mantiene a la vista el elemento elegido al moverse con las flechas.
            .onChange(of: selection.index) {
                if results.indices.contains(selection.index) {
                    proxy.scrollTo(results[selection.index].id)
                }
            }
        }
    }
}

/// Fila de la lista: miniatura o icono, el contenido y la app de donde se copió.
private struct ClipboardWindowRow: View {
    let item: ClipboardItem
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 8) {
            Group {
                switch item.kind {
                case .text: Image(systemName: "text.alignleft")
                case .files: Image(systemName: "doc")
                case .image: ClipboardImage(item: item, size: 24)
                }
            }
            .foregroundStyle(.secondary)
            .frame(width: 24, height: 24)

            Text(item.text.prefix(200).trimmingCharacters(in: .whitespacesAndNewlines))
                .lineLimit(1)
            Spacer()
            if let appName = item.appName {
                Text(appName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 32)
        .background(isSelected ? Color.accentColor.opacity(0.3) : .clear, in: RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
    }
}

/// El elemento elegido en grande, con la ventana de donde se copió.
private struct ClipboardPreview: View {
    let item: ClipboardItem

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            switch item.kind {
            case .image:
                ClipboardImage(item: item, size: 240)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .text:
                ScrollView {
                    // De los textos enormes solo se enseña el principio, para que no se bloquee.
                    Text(item.text.prefix(5_000))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            case .files:
                ScrollView {
                    Text(item.filePaths.joined(separator: "\n"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            if let windowTitle = item.windowTitle {
                Text(windowTitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(10)
        .frame(width: 260)
        .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }
}
