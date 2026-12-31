import Carbon.HIToolbox
import Foundation
import Observation

/// Registra en macOS los atajos de la app, para que funcionen desde cualquier otra.
/// Usa RegisterEventHotKey porque no pide permisos y macOS solo avisa cuando se pulsa un atajo:
/// la app no tiene que escuchar todo el teclado.
@Observable
final class GlobalShortcuts {
    static let shortcutsKey = "shortcuts"

    /// Atajo de cada acción. Las acciones que no están no tienen atajo.
    private(set) var shortcuts: [ShortcutAction: Shortcut]
    /// Acciones cuyo atajo no se ha podido registrar porque ya lo usa otra app.
    private(set) var failedActions: Set<ShortcutAction> = []

    /// Qué hacer con cada acción. Lo rellena ParraOSApp al arrancar.
    @ObservationIgnored var handlers: [ShortcutAction: () -> Void] = [:]
    @ObservationIgnored private var hotKeys: [EventHotKeyRef] = []
    @ObservationIgnored private var eventHandler: EventHandlerRef?

    init() {
        shortcuts = Self.load()
        installHandler()
        registerAll()
    }

    deinit {
        unregisterAll()
        RemoveEventHandler(eventHandler)
    }

    /// Cambia el atajo de una acción, o lo quita con nil. Si otra acción tenía el mismo, se queda sin él.
    func change(_ action: ShortcutAction, to shortcut: Shortcut?) {
        for (other, otherShortcut) in shortcuts where otherShortcut == shortcut {
            shortcuts[other] = nil
        }
        shortcuts[action] = shortcut
        save()
        unregisterAll()
        registerAll()
    }

    /// Deja libres los atajos mientras se graba uno nuevo: si no, macOS no dejaría que llegaran a la ventana.
    func pause() {
        unregisterAll()
    }

    func resume() {
        unregisterAll()
        registerAll()
    }

    // MARK: - Registro en macOS

    private func registerAll() {
        failedActions = []
        for (index, action) in ShortcutAction.allCases.enumerated() {
            guard let shortcut = shortcuts[action] else { continue }

            var hotKey: EventHotKeyRef?
            // El id es la posición de la acción, para reconocerla cuando llegue el aviso.
            let id = EventHotKeyID(signature: 0x5052_4F53, id: UInt32(index)) // "PROS"
            let result = RegisterEventHotKey(UInt32(shortcut.keyCode), UInt32(shortcut.modifiers), id, GetApplicationEventTarget(), 0, &hotKey)
            if result == noErr, let hotKey {
                hotKeys.append(hotKey)
            } else {
                failedActions.insert(action)
            }
        }
    }

    private func unregisterAll() {
        for hotKey in hotKeys {
            UnregisterEventHotKey(hotKey)
        }
        hotKeys.removeAll()
    }

    /// Carbon avisa con una función de C, que no puede usar self: se le pasa como puntero.
    private func installHandler() {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let pointer = Unmanaged.passUnretained(self).toOpaque()

        InstallEventHandler(GetApplicationEventTarget(), { _, event, pointer in
            guard let pointer else { return noErr }
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)

            let action = ShortcutAction.allCases[Int(id.id)]
            Unmanaged<GlobalShortcuts>.fromOpaque(pointer).takeUnretainedValue().handlers[action]?()
            return noErr
        }, 1, &eventType, pointer, &eventHandler)
    }

    // MARK: - Guardado

    /// Se guardan todas las acciones, también las que no tienen atajo: así, si se quita el que venía
    /// por defecto, no vuelve a aparecer.
    private func save() {
        var saved: [String: Shortcut?] = [:]
        for action in ShortcutAction.allCases {
            saved[action.rawValue] = .some(shortcuts[action])
        }
        UserDefaults.standard.set(try? JSONEncoder().encode(saved), forKey: Self.shortcutsKey)
    }

    private static func load() -> [ShortcutAction: Shortcut] {
        let data = UserDefaults.standard.data(forKey: shortcutsKey) ?? Data()
        let saved = (try? JSONDecoder().decode([String: Shortcut?].self, from: data)) ?? [:]

        var shortcuts: [ShortcutAction: Shortcut] = [:]
        for action in ShortcutAction.allCases {
            // Si nunca se ha guardado (acción nueva o primera vez) se usa el de por defecto.
            shortcuts[action] = saved[action.rawValue] ?? action.defaultShortcut
        }
        return shortcuts
    }
}
