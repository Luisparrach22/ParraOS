import AppKit
import Observation

/// Historial de lo último que se ha copiado, para poder recuperarlo.
/// Solo está en memoria, a no ser que se elija en Preferencias conservarlo al cerrar la app.
@Observable
final class ClipboardHistory {
    static let limitKey = "clipboardLimit"
    static let excludedAppsKey = "clipboardExcludedApps"
    static let keepsItemsKey = "clipboardKeepsItems"
    static let plainTextKeyKey = "clipboardPlainTextKey"
    /// Memoria máxima para todas las imágenes juntas: 100 MB.
    static let maximumImageBytes = 100_000_000

    /// Lo copiado, de lo más reciente a lo más antiguo.
    private(set) var items: [ClipboardItem] = [] {
        didSet { scheduleSave() }
    }
    /// Cuántos elementos se guardan como mucho.
    var limit = UserDefaults.standard.object(forKey: limitKey) as? Int ?? 100 {
        didSet {
            UserDefaults.standard.set(limit, forKey: Self.limitKey)
            items = Self.trimmed(items, limit: limit)
        }
    }
    /// Identificadores de las apps de las que no se guarda nada.
    var excludedApps = UserDefaults.standard.stringArray(forKey: excludedAppsKey) ?? [] {
        didSet { UserDefaults.standard.set(excludedApps, forKey: Self.excludedAppsKey) }
    }
    /// Si está activado, el historial se guarda en el disco, sin cifrar. Al desactivarlo se borra.
    var keepsItems = UserDefaults.standard.bool(forKey: keepsItemsKey) {
        didSet {
            UserDefaults.standard.set(keepsItems, forKey: Self.keepsItemsKey)
            if keepsItems {
                scheduleSave()
            } else {
                pendingSave?.cancel()
                saveQueue.async { [store] in store.deleteAll() }
            }
        }
    }
    /// Tecla que pega como texto plano en la ventana del portapapeles.
    var plainTextKey = UserDefaults.standard.string(forKey: plainTextKeyKey) ?? "P" {
        didSet { UserDefaults.standard.set(plainTextKey, forKey: Self.plainTextKeyKey) }
    }
    /// macOS pide permiso para leer lo que copian otras apps y no está concedido.
    private(set) var needsPermission = false

    @ObservationIgnored private let pasteboard: NSPasteboard
    @ObservationIgnored private var lastChangeCount: Int
    @ObservationIgnored private let store: ClipboardStore
    // Una sola cola, para que un guardado no se cruce con el siguiente.
    @ObservationIgnored private let saveQueue = DispatchQueue(label: "ParraOS.portapapeles", qos: .utility)
    @ObservationIgnored private var pendingSave: DispatchWorkItem?

    // Los gestores de contraseñas marcan con estos tipos lo que no se debe guardar.
    private static let privateTypes: [NSPasteboard.PasteboardType] = [
        .init("org.nspasteboard.ConcealedType"),
        .init("org.nspasteboard.TransientType")
    ]

    /// Los tests usan otro portapapeles y otra carpeta para no tocar los del usuario.
    init(pasteboard: NSPasteboard = .general, store: ClipboardStore = .standard) {
        self.pasteboard = pasteboard
        self.store = store
        lastChangeCount = pasteboard.changeCount
        if keepsItems {
            items = store.load()
        }

        // Si se cierra la app con un guardado pendiente, se hace en ese momento.
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            self?.saveNow()
        }
    }

    /// Lo llama SystemMonitor cada segundo, porque macOS no avisa cuando se copia algo.
    /// Mientras no se copie nada solo compara un número, así que casi no gasta.
    func update() {
        guard pasteboard.changeCount != lastChangeCount else { return }
        lastChangeCount = pasteboard.changeCount

        // Si el permiso está en "preguntar", leer haría saltar un aviso cada vez que se copia algo.
        // La primera vez vale "default": se lee para que macOS pregunte y añada la app a Ajustes.
        if #available(macOS 15.4, *) {
            let isBlocked = pasteboard.accessBehavior == .ask || pasteboard.accessBehavior == .alwaysDeny
            if isBlocked != needsPermission {
                needsPermission = isBlocked
            }
            guard !isBlocked else { return }
        }

        let types = pasteboard.types ?? []
        guard !types.contains(where: Self.privateTypes.contains) else { return }

        let app = NSWorkspace.shared.frontmostApplication
        guard !excludedApps.contains(app?.bundleIdentifier ?? "") else { return }
        readItem(types: types, appName: app?.localizedName, windowTitle: app.flatMap(Self.windowTitle))
    }

    /// Vuelve a poner un elemento en el portapapeles para pegarlo con ⌘V.
    func copy(_ item: ClipboardItem, asPlainText: Bool = false) {
        pasteboard.clearContents()

        switch item.kind {
        case .text:
            pasteboard.setString(item.text, forType: .string)
            if !asPlainText {
                for (type, data) in item.formats {
                    pasteboard.setData(data, forType: .init(type))
                }
            }
        case .files where !asPlainText:
            pasteboard.writeObjects(item.filePaths.map { NSURL(fileURLWithPath: $0) })
        case .image where !asPlainText:
            pasteboard.setData(item.image ?? Data(), forType: .png)
        case .files, .image:
            pasteboard.setString(item.text, forType: .string)
        }

        lastChangeCount = pasteboard.changeCount
        add(item)
    }

    func remove(_ item: ClipboardItem) {
        items.removeAll { $0.id == item.id }
    }

    func clear() {
        items.removeAll()
    }

    private func add(_ item: ClipboardItem) {
        items = Self.adding(item, to: items, limit: limit)
    }

    // MARK: - Guardado

    /// Guarda en segundo plano cuando pasan 2 segundos sin cambios, para no escribir en el disco con cada copia.
    private func scheduleSave() {
        guard keepsItems else { return }
        pendingSave?.cancel()

        let save = DispatchWorkItem { [store, items] in try? store.save(items) }
        pendingSave = save
        saveQueue.asyncAfter(deadline: .now() + 2, execute: save)
    }

    /// Guarda ya, si hay algo pendiente, y espera a que termine.
    func saveNow() {
        guard keepsItems, let pendingSave else { return }
        pendingSave.cancel()
        saveQueue.sync { [store, items] in try? store.save(items) }
        self.pendingSave = nil
    }

    // MARK: - Lectura del portapapeles

    /// Primero archivos, porque también traen su nombre como texto. Después texto, y por último imágenes:
    /// apps como Excel copian las celdas de las dos formas.
    private func readItem(types: [NSPasteboard.PasteboardType], appName: String?, windowTitle: String?) {
        if types.contains(.fileURL) {
            let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
            guard !urls.isEmpty else { return }
            let names = urls.map(\.lastPathComponent).joined(separator: ", ")
            add(ClipboardItem(kind: .files, text: names, filePaths: urls.map(\.path), appName: appName, windowTitle: windowTitle))
        } else if let text = pasteboard.string(forType: .string) {
            var formats: [String: Data] = [:]
            for type in [NSPasteboard.PasteboardType.rtf, .html] where types.contains(type) {
                // Los formatos de más de 1 MB no se guardan: se pega el texto normal.
                if let data = pasteboard.data(forType: type), data.count < 1_000_000 {
                    formats[type.rawValue] = data
                }
            }
            add(ClipboardItem(kind: .text, text: text, formats: formats, appName: appName, windowTitle: windowTitle))
        } else if let data = pasteboard.data(forType: .png) ?? pasteboard.data(forType: .tiff) {
            // Pasar una captura a PNG puede tardar décimas de segundo, por eso va en segundo plano.
            DispatchQueue.global(qos: .utility).async { [weak self] in
                guard let bitmap = NSBitmapImageRep(data: data) else { return }
                let png = types.contains(.png) ? data : bitmap.representation(using: .png, properties: [:])
                let size = "Imagen de \(bitmap.pixelsWide) × \(bitmap.pixelsHigh)"
                let item = ClipboardItem(kind: .image, text: size, image: png, appName: appName, windowTitle: windowTitle)
                DispatchQueue.main.async { self?.add(item) }
            }
        }
    }

    /// Título de la ventana activa de una app. Solo se puede leer con el permiso de Accesibilidad.
    private static func windowTitle(of app: NSRunningApplication) -> String? {
        guard AXIsProcessTrusted() else { return nil }
        let element = AXUIElementCreateApplication(app.processIdentifier)
        // Si la app está bloqueada no se espera por ella.
        AXUIElementSetMessagingTimeout(element, 0.1)

        var window: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXFocusedWindowAttribute as CFString, &window) == .success, let window else { return nil }
        var title: CFTypeRef?
        AXUIElementCopyAttributeValue(window as! AXUIElement, kAXTitleAttribute as CFString, &title)
        return title as? String
    }

    // MARK: - Lista

    /// Pone el elemento el primero. Si ya estaba lo sube en vez de repetirlo.
    static func adding(_ item: ClipboardItem, to items: [ClipboardItem], limit: Int) -> [ClipboardItem] {
        guard !item.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return items }
        let others = items.filter { !$0.hasSameContent(as: item) }
        return trimmed([item] + others, limit: limit)
    }

    /// Quita los más antiguos si hay demasiados o si las imágenes ocupan demasiada memoria.
    static func trimmed(_ items: [ClipboardItem], limit: Int) -> [ClipboardItem] {
        var imageBytes = 0
        return items.prefix(limit).filter { item in
            guard let image = item.image else { return true }
            imageBytes += image.count
            return imageBytes <= maximumImageBytes
        }
    }
}
