import AppKit
import Observation

/// Historial de los últimos textos copiados, para poder recuperarlos.
/// Solo está en memoria: al cerrar la app se borra y nunca se escribe en el disco.
@Observable
final class ClipboardHistory {
    /// Textos copiados, del más reciente al más antiguo.
    private(set) var texts: [String] = []
    /// macOS pide permiso para leer lo que copian otras apps y no está concedido.
    private(set) var needsPermission = false

    @ObservationIgnored private let pasteboard = NSPasteboard.general
    @ObservationIgnored private var lastChangeCount = NSPasteboard.general.changeCount

    // Los gestores de contraseñas marcan con estos tipos lo que no se debe guardar.
    private static let privateTypes: [NSPasteboard.PasteboardType] = [
        .init("org.nspasteboard.ConcealedType"),
        .init("org.nspasteboard.TransientType")
    ]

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
        // De los archivos copiados en el Finder solo se podría recuperar el nombre, por eso se descartan.
        guard !types.contains(.fileURL), !types.contains(where: Self.privateTypes.contains) else { return }
        guard let text = pasteboard.string(forType: .string) else { return }
        texts = Self.adding(text, to: texts)
    }

    /// Vuelve a poner un texto en el portapapeles para pegarlo con ⌘V.
    func copy(_ text: String) {
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        lastChangeCount = pasteboard.changeCount
        texts = Self.adding(text, to: texts)
    }

    func clear() {
        texts.removeAll()
    }

    /// Pone el texto el primero. Si ya estaba lo sube en vez de repetirlo, y solo guarda los 20 últimos.
    static func adding(_ text: String, to texts: [String]) -> [String] {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return texts }
        let others = texts.filter { $0 != text }
        return Array(([text] + others).prefix(20))
    }
}
