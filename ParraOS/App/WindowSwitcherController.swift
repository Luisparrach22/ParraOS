import Carbon.HIToolbox
import SwiftUI

/// Panel del selector de ventanas. Se abre con ⌥⇥, se avanza con ⇥ y al soltar ⌥ se pasa a la ventana elegida.
/// Con ⌥S se busca por título, también entre las pestañas, y se elige con ↩.
/// Mientras está abierto recibe él el teclado, así que no hace falta escuchar el de las demás apps.
@MainActor
final class WindowSwitcherController: NSObject, NSWindowDelegate {
    private let switcher: WindowSwitcher
    private let shortcuts: GlobalShortcuts
    private let panel = FloatingPanel()
    private var eventMonitor: Any?

    private var isLoading = false
    /// Veces que se ha pulsado ⇥ antes de que la lista estuviera lista.
    private var pendingMoves = 0
    private var opensSearching = false

    init(switcher: WindowSwitcher, shortcuts: GlobalShortcuts) {
        self.switcher = switcher
        self.shortcuts = shortcuts
        super.init()
        panel.delegate = self
    }

    /// Abre el selector o, si ya está abierto, pasa a la siguiente ventana.
    func next() {
        if panel.isVisible {
            switcher.move(by: 1)
        } else if isLoading {
            pendingMoves += 1
        } else {
            load(searching: false)
        }
    }

    /// Abre el selector para buscar o, si ya está abierto, pasa a buscar.
    func search() {
        if panel.isVisible {
            switcher.startSearching()
        } else if isLoading {
            opensSearching = true
        } else {
            load(searching: true)
        }
    }

    private func load(searching: Bool) {
        guard Accessibility.request() else { return }
        isLoading = true
        pendingMoves = 0
        opensSearching = searching
        Task { await open() }
    }

    private func open() async {
        await switcher.load()
        isLoading = false
        switcher.move(by: pendingMoves)
        guard let selected = switcher.selected else { return }
        if opensSearching {
            switcher.startSearching()
            showPanel()
            return
        }

        // Con una pulsación rápida ya se ha soltado ⌥: se cambia sin llegar a enseñar la lista.
        guard isShortcutHeld(NSEvent.modifierFlags) else {
            switcher.choose(selected)
            return
        }
        showPanel()
    }

    private func isShortcutHeld(_ flags: NSEvent.ModifierFlags) -> Bool {
        shortcuts.shortcuts[.switchWindows]?.isHeld(flags) ?? false
    }

    private func showPanel() {
        let screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main
        guard let screen else { return }
        // La ventana tiene el tamaño máximo y es transparente: el fondo de la vista se ajusta a la lista.
        let size = WindowSwitcherView.maximumSize
        let origin = NSPoint(x: screen.frame.midX - size.width / 2, y: screen.frame.midY - size.height / 2)
        panel.contentView = NSHostingView(rootView: WindowSwitcherView(switcher: switcher) { [weak self] row in
            self?.choose(row)
        })
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        panel.makeKeyAndOrderFront(nil)

        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            guard let self, event.window == panel else { return event }
            return handle(event) ? nil : event
        }
    }

    private func close() {
        guard panel.isVisible else { return }
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
        }
        eventMonitor = nil
        panel.orderOut(nil)
        panel.contentView = nil
    }

    /// Se ha pulsado fuera del selector.
    func windowDidResignKey(_ notification: Notification) {
        close()
    }

    private func choose(_ row: SwitcherRow?) {
        close()
        if let row {
            switcher.choose(row)
        }
    }

    /// Hace lo que corresponda a la tecla. Devuelve false si no es del selector, para que llegue al buscador.
    private func handle(_ event: NSEvent) -> Bool {
        if event.type == .flagsChanged {
            if !switcher.isSearching, !isShortcutHeld(event.modifierFlags) {
                choose(switcher.selected)
            }
            return true
        }

        switch Int(event.keyCode) {
        case kVK_DownArrow:
            switcher.move(by: 1)
        case kVK_UpArrow:
            switcher.move(by: -1)
        case kVK_RightArrow:
            Task { await switcher.expandSelected() }
        case kVK_LeftArrow:
            switcher.collapseSelected()
        case kVK_Tab:
            // ⌥⇥ lo recibe el atajo global; aquí solo llega con ⇧, que va hacia atrás.
            switcher.move(by: event.modifierFlags.contains(.shift) ? -1 : 1)
        case kVK_Return:
            choose(switcher.selected)
        case kVK_Escape:
            close()
        case kVK_ANSI_Q where !switcher.isSearching:
            switcher.quitSelectedApp()
            if switcher.windows.isEmpty {
                close()
            }
        default:
            return !switcher.isSearching
        }
        return true
    }
}
