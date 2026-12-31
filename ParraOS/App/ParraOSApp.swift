import SwiftUI

@main
struct ParraOSApp: App {
    // La App se crea una sola vez al arrancar, así que basta con constantes.
    private let monitor = SystemMonitor()
    private let pomodoro = PomodoroTimer()
    private let controls = AppControls()
    // Se guardan aquí para que el notch y el icono sigan vivos mientras la app esté abierta.
    private let notchController: NotchController
    private let menuBarController: MenuBarController
    private let processWindowController = ProcessWindowController()
    private let clipboardWindowController: ClipboardWindowController
    private let windowSuggestionController = WindowSuggestionController()
    private let windowSwitcherController: WindowSwitcherController

    init() {
        AppAppearance.applySaved()
        notchController = NotchController(monitor: monitor, pomodoro: pomodoro)
        menuBarController = MenuBarController(monitor: monitor, pomodoro: pomodoro, controls: controls, processWindowController: processWindowController)
        clipboardWindowController = ClipboardWindowController(clipboard: monitor.clipboard)
        windowSwitcherController = WindowSwitcherController(switcher: controls.windowSwitcher, shortcuts: controls.shortcuts)
        connectShortcuts()

        let windowSuggestionController = windowSuggestionController
        controls.windowManager.suggest = { space, placed in
            Task { await windowSuggestionController.suggest(for: space, besides: placed) }
        }
    }

    /// Une cada atajo de teclado con lo que hace.
    private func connectShortcuts() {
        let menuBarController = menuBarController
        let clipboardWindowController = clipboardWindowController
        let processWindowController = processWindowController
        let screenDimmer = controls.screenDimmer
        let finderMover = controls.finderMover
        let windowManager = controls.windowManager
        let windowSwitcherController = windowSwitcherController
        let spaceSwitcher = controls.spaceSwitcher

        controls.shortcuts.handlers = [
            .openPanel: { menuBarController.togglePanel() },
            .openProcesses: { processWindowController.open() },
            .openClipboard: { clipboardWindowController.toggle() },
            .pastePlainText: { clipboardWindowController.pasteLastAsPlainText() },
            .switchWindows: { windowSwitcherController.next() },
            .searchWindows: { windowSwitcherController.search() },
            .previousSpace: { spaceSwitcher.move(by: -1) },
            .nextSpace: { spaceSwitcher.move(by: 1) },
            .dimMore: { screenDimmer.changeBrightness(by: -0.1) },
            .dimLess: { screenDimmer.changeBrightness(by: 0.1) },
            .moveFiles: { finderMover.start() },
            .matchWindow: { windowManager.matchPlaced() },
            .saveLayout: { Task { await windowManager.saveLayout() } }
        ]
        for action in ShortcutAction.allCases {
            if let position = action.windowPosition {
                controls.shortcuts.handlers[action] = { windowManager.moveActive(to: position) }
            }
        }
    }

    var body: some Scene {
        // SwiftUI obliga a tener una escena. Esta no se ve: el panel lo abre MenuBarController.
        Settings {
            EmptyView()
        }
        .commands {
            // Sin esto, ⌘, abriría la ventana vacía de esta escena.
            CommandGroup(replacing: .appSettings) {}
        }
    }
}
