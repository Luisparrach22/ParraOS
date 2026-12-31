/// Controles rápidos de la app, juntos para pasarlos a las vistas de una vez.
struct AppControls {
    let sleepBlocker = SleepBlocker()
    let screenDimmer = ScreenDimmer()
    let appBlocker = AppBlocker()
    let shortcuts = GlobalShortcuts()
}
