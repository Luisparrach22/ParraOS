import Carbon.HIToolbox
import Observation
import SwiftUI

/// Ventana abierta que se propone para el hueco libre.
struct WindowSuggestion: Identifiable {
    let window: WindowInfo
    let title: String
    let app: NSRunningApplication

    var id: CGWindowID { window.id }
}

/// Lista que sale en el hueco libre al colocar una ventana a un lado, para elegir la que va al otro.
@MainActor
@Observable
final class WindowSuggestionController: NSObject, NSWindowDelegate {
    private(set) var suggestions: [WindowSuggestion] = []
    var index = 0

    @ObservationIgnored private let panel = FloatingPanel()
    @ObservationIgnored private var keyMonitor: Any?
    @ObservationIgnored private var space = CGRect.zero

    override init() {
        super.init()
        panel.delegate = self
    }

    /// Enseña las demás ventanas en el hueco que ha dejado la que se acaba de colocar.
    func suggest(for space: CGRect, besides placed: CGRect) async {
        close()
        // Se espera a que macOS termine de mover la ventana, para no proponerla a ella misma.
        try? await Task.sleep(for: .seconds(0.15))
        let windows = WindowInfo.visible()
        // El otro lado ya está ocupado: no hay nada que proponer.
        guard !windows.contains(where: { $0.frame.isClose(to: space, margin: 10) }) else { return }

        // Los títulos se piden a cada app, así que se leen en segundo plano.
        suggestions = await Task.detached {
            windows.filter { !$0.frame.isClose(to: placed) }.compactMap { window in
                guard let app = NSRunningApplication(processIdentifier: window.pid), app.activationPolicy == .regular,
                      let title = AppWindow(window)?.title else { return nil }
                return WindowSuggestion(window: window, title: title, app: app)
            }
        }.value
        guard !suggestions.isEmpty else { return }

        self.space = space
        index = 0
        open()
    }

    func choose(_ suggestion: WindowSuggestion) {
        close()
        guard let window = AppWindow(suggestion.window) else { return }
        window.move(to: space)
        window.focus()
        suggestion.app.activate()
    }

    private func open() {
        let size = CGSize(width: min(space.width - 20, 340), height: min(space.height - 20, WindowSuggestionView.height(rows: suggestions.count)))
        panel.contentView = NSHostingView(rootView: WindowSuggestionView(controller: self))
        panel.setFrame(NSRect(x: space.midX - size.width / 2, y: space.midY - size.height / 2, width: size.width, height: size.height), display: true)
        panel.makeKeyAndOrderFront(nil)

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.window == panel else { return event }
            handle(event)
            return nil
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

    /// Se ha pulsado fuera de la lista.
    func windowDidResignKey(_ notification: Notification) {
        close()
    }

    private func handle(_ event: NSEvent) {
        switch Int(event.keyCode) {
        case kVK_UpArrow: index = max(index - 1, 0)
        case kVK_DownArrow: index = min(index + 1, suggestions.count - 1)
        case kVK_Return: choose(suggestions[index])
        case kVK_Escape: close()
        default: break
        }
    }
}
