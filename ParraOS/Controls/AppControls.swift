/// Controles rápidos de la app, juntos para pasarlos a las vistas de una vez.
@MainActor
struct AppControls {
    let sleepBlocker = SleepBlocker()
    let lidSleepBlocker = LidSleepBlocker()
    let screenDimmer = ScreenDimmer()
    let appBlocker = AppBlocker()
    let keyboardCleaner = KeyboardCleaner()
    let diskCleaner = DiskCleaner()
    let finderMover = FinderMover()
    let windowSwitcher = WindowSwitcher()
    let spaceSwitcher = SpaceSwitcher()
    let shortcuts: GlobalShortcuts
    let windowManager: WindowManager
    let windowDragger: WindowDragger

    init() {
        shortcuts = GlobalShortcuts()
        windowManager = WindowManager(shortcuts: shortcuts)
        windowDragger = WindowDragger(windowManager: windowManager)
    }
}
