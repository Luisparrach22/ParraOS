import SwiftUI

/// Pestaña Portapapeles: cuántos textos se guardan.
struct ClipboardPreferences: View {
    @Bindable var clipboard: ClipboardHistory

    var body: some View {
        Form {
            Picker("Textos guardados", selection: $clipboard.limit) {
                ForEach([20, 50, 100, 200, 500], id: \.self) { limit in
                    Text("\(limit)").tag(limit)
                }
            }
        }
        .formStyle(.grouped)
    }
}
