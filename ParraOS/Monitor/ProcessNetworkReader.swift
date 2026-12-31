import Foundation

/// Lee los bytes que ha movido cada proceso con `nettop`, porque macOS no tiene una función pública para ello.
enum ProcessNetworkReader {
    /// Bytes recibidos y enviados por cada proceso con conexiones abiertas.
    static func readBytes() -> [pid_t: (received: UInt64, sent: UInt64)] {
        let nettop = Process()
        nettop.executableURL = URL(fileURLWithPath: "/usr/bin/nettop")
        // Una sola lectura por proceso (-P -L 1), con los bytes exactos (-x). Con -n no busca el nombre de cada
        // dirección en internet: sin él tarda 5 segundos en vez de 0,03.
        nettop.arguments = ["-P", "-L", "1", "-n", "-x", "-J", "bytes_in,bytes_out"]
        let pipe = Pipe()
        nettop.standardOutput = pipe
        nettop.standardError = FileHandle.nullDevice
        do {
            try nettop.run()
        } catch {
            return [:]
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return parse(String(decoding: data, as: UTF8.self))
    }

    /// Cada línea es "nombre.pid,recibidos,enviados,". El nombre puede llevar puntos, así que el pid es lo que va tras el último.
    static func parse(_ text: String) -> [pid_t: (received: UInt64, sent: UInt64)] {
        var bytes: [pid_t: (received: UInt64, sent: UInt64)] = [:]
        for line in text.split(separator: "\n") {
            let columns = line.split(separator: ",")
            guard columns.count == 3, let pid = columns[0].split(separator: ".").last.flatMap({ pid_t($0) }),
                  let received = UInt64(columns[1]), let sent = UInt64(columns[2]) else { continue }
            bytes[pid] = (received, sent)
        }
        return bytes
    }
}
