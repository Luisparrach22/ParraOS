import AppKit
import Observation

/// Ventana que se puede elegir en el selector.
struct SwitcherWindow: Identifiable {
    let id = UUID()
    let pid: pid_t
    let appName: String
    let title: String
    var isMinimized = false
    /// Es nil si la ventana está en otro escritorio: entonces se activa su app y macOS cambia a él.
    var window: AppWindow?
}

/// Estado del selector de ventanas: las que hay y la elegida.
@MainActor
@Observable
final class WindowSwitcher {
    private(set) var windows: [SwitcherWindow] = []
    private(set) var index = 0

    /// Apps por orden de uso, la más reciente primero. Sirve para ordenar las ventanas que no se ven.
    @ObservationIgnored private var recentApps: [pid_t] = []

    init() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] notification in
            guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            let pid = app.processIdentifier
            MainActor.assumeIsolated { self?.appActivated(pid) }
        }
        center.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [weak self] notification in
            guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            let pid = app.processIdentifier
            MainActor.assumeIsolated { self?.recentApps.removeAll { $0 == pid } }
        }
    }

    var selected: SwitcherWindow? {
        windows.indices.contains(index) ? windows[index] : nil
    }

    /// Lee las ventanas abiertas en segundo plano, porque hay que preguntar a cada app.
    func load() async {
        let recentApps = recentApps
        let windows = await Task.detached(priority: .userInitiated) { Self.readWindows(recentApps: recentApps) }.value
        show(windows)
    }

    /// Empieza con la segunda elegida: la primera es la que ya se está usando.
    func show(_ windows: [SwitcherWindow]) {
        self.windows = windows
        index = windows.count > 1 ? 1 : 0
    }

    /// Al pasar del final vuelve al principio, y al revés.
    func move(by offset: Int) {
        guard !windows.isEmpty else { return }
        index = (index + offset + windows.count) % windows.count
    }

    func choose(_ window: SwitcherWindow) {
        if let appWindow = window.window {
            appWindow.focus()
        } else {
            AppWindow.activate(window.pid)
        }
    }

    /// Cierra la app de la ventana elegida y quita sus ventanas de la lista.
    func quitSelectedApp() {
        guard let pid = selected?.pid else { return }
        // Igual que ⌘Q: si hay cambios sin guardar, la app pregunta antes.
        NSRunningApplication(processIdentifier: pid)?.terminate()
        windows.removeAll { $0.pid == pid }
        index = max(0, min(index, windows.count - 1))
    }

    private func appActivated(_ pid: pid_t) {
        recentApps.removeAll { $0 == pid }
        recentApps.insert(pid, at: 0)
    }

    // MARK: - Lectura

    private nonisolated static func readWindows(recentApps: [pid_t]) -> [SwitcherWindow] {
        let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }
        let visible = WindowInfo.visible()
        let all = WindowInfo.all()

        // A la vez, para que una app lenta no haga esperar a las demás.
        var results = [[(window: SwitcherWindow, order: Int)]](repeating: [], count: apps.count)
        results.withUnsafeMutableBufferPointer { buffer in
            let pointer = UncheckedPointer(base: buffer.baseAddress)
            DispatchQueue.concurrentPerform(iterations: apps.count) { index in
                pointer.base?[index] = read(apps[index], visible: visible, all: all)
            }
        }
        return sorted(results.flatMap { $0 }, recentApps: recentApps)
    }

    /// Cada tarea escribe solo en su posición, así que no se pisan.
    private struct UncheckedPointer<Element>: @unchecked Sendable {
        let base: UnsafeMutablePointer<Element>?
    }

    /// Ventanas de una app con su posición en la pantalla, de delante a atrás. Las que no se ven van al final.
    private nonisolated static func read(_ app: NSRunningApplication, visible: [WindowInfo], all: [WindowInfo]) -> [(window: SwitcherWindow, order: Int)] {
        let pid = app.processIdentifier
        let name = app.localizedName ?? ""
        let windows = AppWindow.all(of: pid).filter(\.isStandard)

        if windows.isEmpty {
            // Accesibilidad solo da las ventanas de este escritorio: si tiene en otro, sale la app.
            guard all.contains(where: { $0.pid == pid }) else { return [] }
            return [(SwitcherWindow(pid: pid, appName: name, title: name), Int.max)]
        }
        return windows.map { window in
            let frame = window.frame ?? .zero
            let order = visible.firstIndex { $0.pid == pid && $0.frame.isClose(to: frame) }
            return (SwitcherWindow(pid: pid, appName: name, title: window.title, isMinimized: window.isMinimized, window: window), order ?? Int.max)
        }
    }

    /// Primero las que se ven, de delante a atrás, que es el orden en que se han usado. Después el resto, por app reciente.
    nonisolated static func sorted(_ windows: [(window: SwitcherWindow, order: Int)], recentApps: [pid_t]) -> [SwitcherWindow] {
        windows.sorted { first, second in
            if first.order != second.order {
                return first.order < second.order
            }
            let firstApp = recentApps.firstIndex(of: first.window.pid) ?? Int.max
            let secondApp = recentApps.firstIndex(of: second.window.pid) ?? Int.max
            return firstApp < secondApp
        }.map(\.window)
    }
}
