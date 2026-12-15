import SwiftUI

/// Panel que se abre al pulsar el icono de la barra de menú.
struct MenuBarView: View {
    let monitor: SystemMonitor
    let notchController: NotchController

    var body: some View {
        let stats = monitor.stats

        VStack(alignment: .leading, spacing: 8) {
            Text("MediMac")
                .font(.headline)

            Divider()

            LabeledContent("CPU", value: Formatters.percent(stats.cpuUsage))
            LabeledContent("RAM", value: Formatters.memory(used: stats.memoryUsed, total: stats.memoryTotal))
            LabeledContent("GPU", value: Formatters.percent(stats.gpuUsage))
            LabeledContent("Disco libre", value: Formatters.diskSpace(stats.diskFree))
            LabeledContent("Lectura", value: Formatters.speed(stats.diskReadSpeed))
            LabeledContent("Escritura", value: Formatters.speed(stats.diskWriteSpeed))

            Divider()

            Button(notchController.isVisible ? "Ocultar notch" : "Mostrar en notch") {
                notchController.toggle()
            }
        }
        .monospacedDigit()
        .padding()
        .frame(width: 260)
    }
}
