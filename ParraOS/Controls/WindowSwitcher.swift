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
    /// Es nil hasta que se leen, que solo se hace al buscar o al desplegarla.
    var tabs: [WindowTab]?
}

/// Fila del selector: una ventana o una de sus pestañas.
struct SwitcherRow: Identifiable {
    let window: SwitcherWindow
    /// Posición de la pestaña, o nil si la fila es la ventana.
    var tabIndex: Int?

    var id: String { "\(window.id) \(tabIndex ?? -1)" }
    var tab: WindowTab? { tabIndex.flatMap { window.tabs?[$0] } }
}

/// Estado del selector de ventanas: las que hay, lo que se busca y la fila elegida.
@MainActor
@Observable
final class WindowSwitcher {
    static let excludedAppsKey = "tabExcludedApps"

    /// Apps en las que no se leen las pestañas.
    var excludedApps = UserDefaults.standard.stringArray(forKey: excludedAppsKey) ?? [] {
        didSet { UserDefaults.standard.set(excludedApps, forKey: Self.excludedAppsKey) }
    }

    private(set) var windows: [SwitcherWindow] = []
    private(set) var index = 0
    var isSearching = false
    /// Al cambiar la búsqueda se vuelve al primer resultado.
    var query = "" {
        didSet { index = 0 }
    }
    private var expandedWindows: Set<UUID> = []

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

    /// Sin búsqueda, las ventanas y las pestañas de las desplegadas. Con ella, las ventanas y pestañas que coinciden.
    var rows: [SwitcherRow] {
        windows.flatMap { window in
            let tabRows = (window.tabs ?? []).indices.map { SwitcherRow(window: window, tabIndex: $0) }
            if query.isEmpty {
                return [SwitcherRow(window: window)] + (expandedWindows.contains(window.id) ? tabRows : [])
            }
            let isMatch = matches(window.title) || matches(window.appName)
            return (isMatch ? [SwitcherRow(window: window)] : []) + tabRows.filter { matches($0.tab?.title ?? "") }
        }
    }

    var selected: SwitcherRow? {
        let rows = rows
        return rows.indices.contains(index) ? rows[index] : nil
    }

    /// Sin distinguir mayúsculas ni tildes.
    private func matches(_ text: String) -> Bool {
        text.localizedStandardContains(query)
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
        isSearching = false
        query = ""
        expandedWindows = []
        index = windows.count > 1 ? 1 : 0
    }

    /// Pasa a buscar por título y lee las pestañas de todas las ventanas, que van saliendo según llegan.
    func startSearching() {
        guard !isSearching else { return }
        isSearching = true
        index = 0
        for window in windows {
            Task { await loadTabs(of: window.id) }
        }
    }

    /// Enseña las pestañas de la ventana elegida.
    func expandSelected() async {
        guard let id = selected?.window.id else { return }
        await loadTabs(of: id)
        expandedWindows.insert(id)
    }

    func collapseSelected() {
        guard query.isEmpty, let id = selected?.window.id, expandedWindows.contains(id) else { return }
        expandedWindows.remove(id)
        // La elegida pasa a ser la ventana, aunque se estuviera en una de sus pestañas.
        index = rows.firstIndex { $0.window.id == id } ?? 0
    }

    private func loadTabs(of id: UUID) async {
        guard let window = windows.first(where: { $0.id == id }), window.tabs == nil, let appWindow = window.window else { return }
        let app = NSRunningApplication(processIdentifier: window.pid)?.bundleIdentifier ?? ""
        guard !excludedApps.contains(app) else { return }

        let tabs = await Task.detached(priority: .userInitiated) { appWindow.tabs() }.value
        // Mientras se leían ha podido cambiar la lista.
        guard let index = windows.firstIndex(where: { $0.id == id }) else { return }
        // Las filas nuevas pueden salir antes de la elegida: se vuelve a buscar para que no cambie.
        let selectedID = selected?.id
        windows[index].tabs = tabs
        self.index = rows.firstIndex { $0.id == selectedID } ?? 0
    }

    /// Al pasar del final vuelve al principio, y al revés.
    func move(by offset: Int) {
        let count = rows.count
        guard count > 0 else { return }
        index = (index + offset + count) % count
    }

    func choose(_ row: SwitcherRow) {
        if let appWindow = row.window.window {
            appWindow.focus()
            if let tab = row.tab {
                // Se espera a que la ventana llegue al frente, porque al hacerlo vuelve a poner la pestaña que tenía.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { tab.select() }
            }
        } else {
            AppWindow.activate(row.window.pid)
        }
    }

    /// Cierra la app de la ventana elegida y quita sus ventanas de la lista.
    func quitSelectedApp() {
        guard let pid = selected?.window.pid else { return }
        // Igual que ⌘Q: si hay cambios sin guardar, la app pregunta antes.
        NSRunningApplication(processIdentifier: pid)?.terminate()
        windows.removeAll { $0.pid == pid }
        index = max(0, min(index, rows.count - 1))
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
        let windows = AppWindow.all(of: pid).filter(\.isSelectable)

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
