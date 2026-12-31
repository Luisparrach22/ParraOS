import SwiftUI

/// Lista de ventanas abiertas, con el icono de su app.
struct WindowSwitcherView: View {
    static let maximumSize = CGSize(width: 560, height: 480)
    private static let rowHeight: CGFloat = 36

    let switcher: WindowSwitcher
    let choose: (SwitcherWindow) -> Void

    var body: some View {
        VStack(spacing: 10) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(switcher.windows.enumerated()), id: \.element.id) { index, window in
                            row(window, isSelected: index == switcher.index)
                        }
                    }
                }
                .frame(height: min(CGFloat(switcher.windows.count) * Self.rowHeight, 396))
                .onChange(of: switcher.index) {
                    proxy.scrollTo(switcher.selected?.id)
                }
            }

            Text("Q cerrar la app   ⎋ cancelar")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .foregroundStyle(Color.primary, Color.primary.opacity(0.75), Color.primary.opacity(0.5))
        .panelBackground()
        .frame(width: Self.maximumSize.width, height: Self.maximumSize.height)
    }

    private func row(_ window: SwitcherWindow, isSelected: Bool) -> some View {
        HStack(spacing: 8) {
            if let icon = NSRunningApplication(processIdentifier: window.pid)?.icon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 24, height: 24)
            }
            Text(window.title.isEmpty ? window.appName : window.title)
                .lineLimit(1)
            Spacer()
            if window.window == nil {
                Text("Otro escritorio")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if window.isMinimized {
                Text("Minimizada")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(window.appName)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
        .frame(height: Self.rowHeight)
        .background(isSelected ? Color.accentColor.opacity(0.3) : .clear, in: RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
        .onTapGesture { choose(window) }
    }
}
