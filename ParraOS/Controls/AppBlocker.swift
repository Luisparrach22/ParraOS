import AppKit
import Observation

/// Cierra las apps de una lista en cuanto se abren.
@Observable
final class AppBlocker {
    static let blockedAppsKey = "blockedApps"

    /// Identificadores de las apps bloqueadas, por ejemplo "com.apple.Music".
    var blockedApps = UserDefaults.standard.stringArray(forKey: blockedAppsKey) ?? [] {
        didSet { UserDefaults.standard.set(blockedApps, forKey: Self.blockedAppsKey) }
    }

    init() {
        // macOS avisa al abrirse una app, así que no gasta nada mientras tanto.
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [weak self] notification in
            guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            if self?.isBlocked(app.bundleIdentifier) == true {
                // Acaba de abrirse y no hay nada que guardar, así que se cierra sin preguntar.
                app.forceTerminate()
            }
        }
    }

    func isBlocked(_ bundleIdentifier: String?) -> Bool {
        guard let bundleIdentifier else { return false }
        return blockedApps.contains(bundleIdentifier)
    }
}
