import AppKit
import Carbon.HIToolbox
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
    /// Atajos de las zonas de ventana. Varias zonas pueden compartir uno, también con una acción de ventanas.
    @ObservationIgnored var zoneShortcuts: [Shortcut] = [] {
        didSet {
            guard zoneShortcuts != oldValue else { return }
            unregisterAll()
            registerAll()
        }
    }
    @ObservationIgnored var zoneHandler: ((Shortcut) -> Void)?
    private(set) var failedZoneShortcuts: [Shortcut] = []

    /// Botón de Preferencias que está esperando a que se pulse su atajo nuevo.
    private(set) var recordingID: String?
    @ObservationIgnored private var keyMonitor: Any?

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

    // MARK: - Grabación de un atajo nuevo

    /// Espera a que se pulse un atajo. Con ⌫ devuelve nil, para quitarlo, y con ⎋ se cancela.
    func startRecording(_ id: String, change: @escaping (Shortcut?) -> Void) {
        stopRecording()
        recordingID = id
        // Se dejan libres los atajos: si no, macOS no dejaría que llegaran a la ventana.
        unregisterAll()

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if let shortcut = Shortcut(event: event) {
                change(shortcut)
                self?.stopRecording()
            } else if Int(event.keyCode) == kVK_Delete {
                change(nil)
                self?.stopRecording()
            } else if Int(event.keyCode) == kVK_Escape {
                self?.stopRecording()
            }
            // Con nil la tecla no llega a la ventana.
            return nil
        }
    }

    func stopRecording() {
        guard let keyMonitor else { return }
        NSEvent.removeMonitor(keyMonitor)
        self.keyMonitor = nil
        recordingID = nil
        unregisterAll()
        registerAll()
    }

    // MARK: - Registro en macOS

    private func registerAll() {
        failedActions = []
        for (index, action) in ShortcutAction.allCases.enumerated() {
            // El id es la posición de la acción, para reconocerla cuando llegue el aviso.
            if let shortcut = shortcuts[action], !register(shortcut, id: index) {
                failedActions.insert(action)
            }
        }

        failedZoneShortcuts = []
        for (index, shortcut) in zoneShortcuts.enumerated() {
            // macOS no deja registrar dos veces el mismo: si lo tiene una acción u otra zona ya está hecho.
            guard !shortcuts.values.contains(shortcut), zoneShortcuts.firstIndex(of: shortcut) == index else { continue }
            if !register(shortcut, id: ShortcutAction.allCases.count + index) {
                failedZoneShortcuts.append(shortcut)
            }
        }
    }

    private func register(_ shortcut: Shortcut, id: Int) -> Bool {
        var hotKey: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: 0x5052_4F53, id: UInt32(id)) // "PROS"
        let result = RegisterEventHotKey(UInt32(shortcut.keyCode), UInt32(shortcut.modifiers), hotKeyID, GetApplicationEventTarget(), 0, &hotKey)
        guard result == noErr, let hotKey else { return false }
        hotKeys.append(hotKey)
        return true
    }

    /// Se ha pulsado el atajo registrado con ese id: primero van los de las acciones y después los de las zonas.
    private func pressed(_ id: Int) {
        let actions = ShortcutAction.allCases
        let shortcut = id < actions.count ? shortcuts[actions[id]] : zoneShortcuts[id - actions.count]

        if let shortcut, zoneShortcuts.contains(shortcut) {
            zoneHandler?(shortcut)
        } else {
            handlers[actions[id]]?()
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

            Unmanaged<GlobalShortcuts>.fromOpaque(pointer).takeUnretainedValue().pressed(Int(id.id))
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
