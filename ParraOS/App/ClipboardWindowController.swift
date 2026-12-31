import Carbon.HIToolbox
import SwiftUI

/// Ventana del portapapeles, que se abre con un atajo y se maneja con el teclado.
/// Se abre y se cierra sin animación, para que sea inmediata.
@MainActor
final class ClipboardWindowController: NSObject, NSWindowDelegate {
    private let clipboard: ClipboardHistory
    private let selection: ClipboardSelection
    private let panel = FloatingPanel()
    private var keyMonitor: Any?

    init(clipboard: ClipboardHistory) {
        self.clipboard = clipboard
        selection = ClipboardSelection(clipboard: clipboard)
        super.init()
        panel.delegate = self
    }

    func toggle() {
        if panel.isVisible {
            close()
        } else {
            open()
        }
    }

    /// Pega el último texto copiado sin su formato, sin abrir la ventana.
    func pasteLastAsPlainText() {
        clipboard.update()
        guard let item = clipboard.items.first(where: { $0.kind == .text }) else { return }
        clipboard.copy(item, asPlainText: true)
        Paster.paste()
    }

    private func open() {
        // Lo que se haya copiado hace menos de un segundo todavía no está en el historial.
        clipboard.update()
        selection.reset()

        // Centrada en la pantalla donde está el ratón.
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        guard let screen else { return }
        let size = ClipboardWindowView.size
        let origin = NSPoint(x: screen.frame.midX - size.width / 2, y: screen.frame.midY - size.height / 2)

        let view = ClipboardWindowView(selection: selection) { [weak self] item in
            self?.paste(item)
        }
        // La vista solo existe mientras la ventana está abierta, así cerrada no gasta nada.
        panel.contentView = NSHostingView(rootView: view)
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        panel.makeKeyAndOrderFront(nil)

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.window == panel else { return event }
            // Con nil la tecla no sigue hasta el campo de búsqueda.
            return handle(event) ? nil : event
        }
    }

    private func close() {
        guard panel.isVisible else { return }
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
        }
        keyMonitor = nil
        panel.orderOut(nil)
        panel.contentView = nil
    }

    /// Se ha pulsado fuera de la ventana.
    func windowDidResignKey(_ notification: Notification) {
        close()
    }

    private func paste(_ item: ClipboardItem, asPlainText: Bool = false) {
        clipboard.copy(item, asPlainText: asPlainText)
        close()
        Paster.paste()
    }

    /// Hace lo que corresponda a la tecla. Devuelve false si no es de la ventana, para que llegue al buscador.
    private func handle(_ event: NSEvent) -> Bool {
        switch Int(event.keyCode) {
        case kVK_UpArrow:
            selection.move(by: -1)
        case kVK_DownArrow:
            selection.move(by: 1)
        case kVK_Return:
            if let item = selection.selectedItem {
                paste(item)
            }
        case kVK_Escape:
            // La primera vez sale de la búsqueda y la segunda cierra la ventana.
            if selection.isSearching {
                selection.reset()
            } else {
                close()
            }
        case kVK_ANSI_F where event.modifierFlags.contains(.command):
            selection.isSearching = true
        default:
            // Mientras se busca, el resto de teclas son para escribir.
            guard !selection.isSearching else { return false }
            handleListKey(event)
        }
        return true
    }

    /// Teclas que solo funcionan cuando no se está escribiendo en el buscador.
    private func handleListKey(_ event: NSEvent) {
        if event.keyCode == kVK_Space {
            selection.showsPreview.toggle()
        } else if event.keyCode == kVK_Delete {
            selection.removeSelected()
        } else if event.charactersIgnoringModifiers?.uppercased() == clipboard.plainTextKey, let item = selection.selectedItem {
            paste(item, asPlainText: true)
        }
    }
}
