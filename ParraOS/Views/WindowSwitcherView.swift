import SwiftUI

/// Lista de ventanas abiertas, con el icono de su app, y sus pestañas si se despliegan o se buscan.
struct WindowSwitcherView: View {
    static let maximumSize = CGSize(width: 560, height: 480)
    private static let rowHeight: CGFloat = 36

    @Bindable var switcher: WindowSwitcher
    let choose: (SwitcherRow) -> Void

    @FocusState private var isSearchFocused: Bool

    var body: some View {
        // Se calculan una vez para no filtrar varias veces en cada redibujado.
        let rows = switcher.rows

        VStack(spacing: 10) {
            if switcher.isSearching {
                search
            }

            if rows.isEmpty {
                Text("No hay resultados")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: Self.rowHeight)
            } else {
                list(rows)
            }

            Text(switcher.isSearching ? "↩ elegir   → ver pestañas   ⎋ cancelar" : "Q cerrar la app   → ver pestañas   ⎋ cancelar")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .foregroundStyle(Color.primary, Color.primary.opacity(0.75), Color.primary.opacity(0.5))
        .panelBackground()
        .frame(width: Self.maximumSize.width, height: Self.maximumSize.height)
    }

    private var search: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Buscar ventanas y pestañas", text: $switcher.query)
                .textFieldStyle(.plain)
                .focused($isSearchFocused)
                .onAppear { isSearchFocused = true }
        }
        .padding(8)
        .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }

    private func list(_ rows: [SwitcherRow]) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        WindowSwitcherRow(row: row, isSelected: index == switcher.index)
                            .frame(height: Self.rowHeight)
                            .onTapGesture { choose(row) }
                    }
                }
            }
            .frame(height: min(CGFloat(rows.count) * Self.rowHeight, 360))
            // Mantiene a la vista la fila elegida.
            .onChange(of: switcher.index) {
                if rows.indices.contains(switcher.index) {
                    proxy.scrollTo(rows[switcher.index].id)
                }
            }
        }
    }
}

private struct WindowSwitcherRow: View {
    let row: SwitcherRow
    let isSelected: Bool

    var body: some View {
        let window = row.window

        HStack(spacing: 8) {
            if let icon = NSRunningApplication(processIdentifier: window.pid)?.icon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: row.tab == nil ? 24 : 16, height: row.tab == nil ? 24 : 16)
            }
            Text(row.tab?.title ?? (window.title.isEmpty ? window.appName : window.title))
                .lineLimit(1)
            Spacer()
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.trailing, 8)
        // Las pestañas van metidas hacia dentro, debajo de su ventana.
        .padding(.leading, row.tab == nil ? 8 : 40)
        .frame(maxHeight: .infinity)
        .background(isSelected ? Color.accentColor.opacity(0.3) : .clear, in: RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
    }

    private var detail: String {
        if row.tab != nil {
            return "Pestaña"
        } else if row.window.window == nil {
            return "Otro escritorio · \(row.window.appName)"
        } else if row.window.isMinimized {
            return "Minimizada · \(row.window.appName)"
        }
        return row.window.appName
    }
}
