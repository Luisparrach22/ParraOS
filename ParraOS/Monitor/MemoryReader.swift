import Foundation

/// Lee la memoria RAM con `host_statistics64`.
struct MemoryReader {
    /// Memoria física total del Mac en bytes.
    let totalMemory = ProcessInfo.processInfo.physicalMemory

    /// Devuelve la memoria usada en bytes, como el Monitor de Actividad: toda la del Mac menos la libre
    /// y la de caché, que macOS puede recuperar en cualquier momento. Si falla devuelve 0.
    /// Se resta en vez de sumar apps + cableada + comprimida porque macOS no cuenta en ellas
    /// la memoria reservada por el hardware (unos 0,6 GB en un Mac de 16 GB).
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

        // Libres + caché (archivos y páginas que se pueden purgar). Las leídas por adelantado (speculative)
        // están contadas en free_count y también en external_page_count, por eso se restan una vez.
        let availablePages = UInt64(stats.free_count) + UInt64(stats.external_page_count)
            + UInt64(stats.purgeable_count) - UInt64(stats.speculative_count)
        return totalMemory - availablePages * UInt64(vm_kernel_page_size)
    }
}
