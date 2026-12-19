import Foundation

/// Lee la memoria RAM con `host_statistics64`.
struct MemoryReader {
    /// Memoria física total del Mac en bytes.
    let totalMemory = ProcessInfo.processInfo.physicalMemory

    /// Devuelve la memoria usada en bytes, calculada igual que el Monitor de Actividad:
    /// memoria de apps + memoria cableada + memoria comprimida. Si falla devuelve 0.
    func readUsedMemory() -> UInt64 {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.stride / MemoryLayout<integer_t>.stride)

        // host_statistics64 espera un puntero a integer_t, así que se reinterpreta el struct.
        let result = withUnsafeMutablePointer(to: &stats) { statsPointer in
            statsPointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPointer in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPointer, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }

        // Memoria de apps = páginas internas (de los procesos) menos las que se pueden purgar.
        let internalPages = UInt64(stats.internal_page_count)
        let purgeablePages = UInt64(stats.purgeable_count)
        let appPages = internalPages > purgeablePages ? internalPages - purgeablePages : 0

        let usedPages = appPages + UInt64(stats.wire_count) + UInt64(stats.compressor_page_count)
        return usedPages * UInt64(vm_kernel_page_size)
    }
}
