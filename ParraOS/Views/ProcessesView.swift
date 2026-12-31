import Charts
import SwiftUI

/// Consumo de cada proceso, con buscador y el historial del elegido o de todo el Mac.
struct ProcessesView: View {
    @Bindable var monitor: ProcessMonitor

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            charts
            TextField("Buscar un proceso", text: $monitor.query)
                .textFieldStyle(.roundedBorder)
            table
        }
        .padding()
        .monospacedDigit()
        .frame(minWidth: 600, minHeight: 440)
    }

    /// Nombre y detalle de la fila elegida.
    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(monitor.selected?.name ?? "Todo el Mac")
                    .font(.headline)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
            }
            Spacer()
            if monitor.selected != nil {
                Button("Ver todo el Mac") { monitor.selectedID = nil }
            }
        }
    }

    private var detail: String {
        guard let row = monitor.selected else { return "Últimos 5 minutos con la ventana abierta" }
        if row.id == ProcessRow.systemID {
            return "Piezas de macOS. Solo salen las que gastan algo"
        } else if row.pid == 0 {
            return "macOS solo deja saber la CPU que gastan entre todos"
        }
        return "PID \(row.pid) · \(row.path)"
    }

    private var charts: some View {
        // Se leen una vez para no buscar el historial en cada gráfica.
        let samples = monitor.samples

        return HStack(spacing: 12) {
            UsageChart(title: "CPU", value: Formatters.decimalPercent(samples.last?.cpu ?? 0), samples: samples, color: .appGreen) { $0.cpu }
            UsageChart(title: "Memoria", value: Formatters.shortMemory(samples.last?.memory ?? 0), samples: samples, color: .appAmber) {
                Double($0.memory) / 1_073_741_824
            }
        }
        .frame(height: 130)
    }

    private var table: some View {
        Table(monitor.visibleRows, children: \.children, selection: $monitor.selectedID, sortOrder: $monitor.sortOrder) {
            TableColumn("Proceso", value: \.name)
                .width(min: 180, ideal: 260)
            TableColumn("CPU", value: \.cpu) { Text(Formatters.decimalPercent($0.cpu)) }
                .width(70)
            TableColumn("Memoria", value: \.memory) { Text(Formatters.shortMemory($0.memory)) }
                .width(80)
            TableColumn("Bajada", value: \.download) { Text(Formatters.speed($0.download)) }
                .width(80)
            TableColumn("Subida", value: \.upload) { Text(Formatters.speed($0.upload)) }
                .width(80)
        }
    }
}

/// Gráfica con el historial de un valor.
private struct UsageChart: View {
    let title: String
    let value: String
    let samples: [UsageSample]
    let color: Color
    let number: (UsageSample) -> Double

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(value)
                    .fontWeight(.medium)
            }
            Chart(samples) { sample in
                AreaMark(x: .value("Hora", sample.date), y: .value(title, number(sample)))
                    .foregroundStyle(color.opacity(0.25))
                LineMark(x: .value("Hora", sample.date), y: .value(title, number(sample)))
                    .foregroundStyle(color)
            }
            .chartXAxis(.hidden)
            .chartYAxis { AxisMarks(values: .automatic(desiredCount: 3)) }
        }
        .card()
    }
}
