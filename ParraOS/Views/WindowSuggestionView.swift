import SwiftUI

/// Lista de ventanas para el hueco libre, con el icono de su app y el título.
struct WindowSuggestionView: View {
    let controller: WindowSuggestionController

    static func height(rows: Int) -> CGFloat {
        CGFloat(rows) * 38 + 62
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("¿Qué ventana va aquí?")
                .font(.headline)

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(Array(controller.suggestions.enumerated()), id: \.element.id) { index, suggestion in
                            row(suggestion, isSelected: index == controller.index)
                        }
                    }
                }
                .onChange(of: controller.index) {
                    proxy.scrollTo(controller.suggestions[controller.index].id)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .panelBackground()
    }

    private func row(_ suggestion: WindowSuggestion, isSelected: Bool) -> some View {
        HStack(spacing: 8) {
            if let icon = suggestion.app.icon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 24, height: 24)
            }
            // Algunas ventanas no tienen título: se enseña el nombre de la app.
            Text(suggestion.title.isEmpty ? suggestion.app.localizedName ?? "" : suggestion.title)
                .lineLimit(1)
            Spacer()
        }
        .padding(.horizontal, 8)
        .frame(height: 36)
        .background(isSelected ? Color.accentColor.opacity(0.3) : .clear, in: RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
        .onTapGesture { controller.choose(suggestion) }
    }
}
