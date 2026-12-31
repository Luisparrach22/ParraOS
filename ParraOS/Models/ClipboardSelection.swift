import Observation

/// Estado de la ventana del portapapeles: lo que se busca y el elemento elegido.
@Observable
final class ClipboardSelection {
    let clipboard: ClipboardHistory

    /// Al cambiar la búsqueda se vuelve al primer resultado.
    var query = "" {
        didSet { index = 0 }
    }
    var index = 0
    var isSearching = false
    var showsPreview = false

    init(clipboard: ClipboardHistory) {
        self.clipboard = clipboard
    }

    var results: [ClipboardItem] {
        query.isEmpty ? clipboard.items : clipboard.items.filter { $0.matches(query) }
    }

    var selectedItem: ClipboardItem? {
        let results = results
        return results.indices.contains(index) ? results[index] : nil
    }

    func move(by offset: Int) {
        index = max(0, min(index + offset, results.count - 1))
    }

    /// Borra el elemento elegido y deja elegido el siguiente.
    func removeSelected() {
        guard let selectedItem else { return }
        clipboard.remove(selectedItem)
        move(by: 0)
    }

    /// Deja todo como al abrir la ventana por primera vez.
    func reset() {
        query = ""
        isSearching = false
        showsPreview = false
    }
}
