import SwiftUI

/// Formulario para crear o editar una zona de ventana.
struct ZoneEditor: View {
    let isNew: Bool
    let save: (WindowZone) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var zone: WindowZone
    // Las medidas se escriben como texto: 0.4, 25% o 1/3.
    @State private var x: String
    @State private var y: String
    @State private var width: String
    @State private var height: String

    init(zone: WindowZone, isNew: Bool, save: @escaping (WindowZone) -> Void) {
        self.isNew = isNew
        self.save = save
        _zone = State(initialValue: zone)
        _x = State(initialValue: WindowZone.text(from: zone.x))
        _y = State(initialValue: WindowZone.text(from: zone.y))
        _width = State(initialValue: WindowZone.text(from: zone.width))
        _height = State(initialValue: WindowZone.text(from: zone.height))
    }

    /// La zona con lo que hay escrito, o nil si alguna medida no vale.
    private var editedZone: WindowZone? {
        guard let x = WindowZone.value(from: x), let y = WindowZone.value(from: y),
              let width = WindowZone.value(from: width), let height = WindowZone.value(from: height)
        else { return nil }
        var zone = zone
        zone.x = x
        zone.y = y
        zone.width = width
        zone.height = height
        return zone.isValid && !zone.name.isEmpty ? zone : nil
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                if isNew {
                    Menu("Usar una plantilla") {
                        ForEach(WindowZone.templates) { template in
                            Button(template.name) { use(template) }
                        }
                    }
                }
                TextField("Nombre", text: $zone.name)
                TextField("Desde la izquierda", text: $x)
                TextField("Desde arriba", text: $y)
                TextField("Ancho", text: $width)
                TextField("Alto", text: $height)
                Picker("Pantallas", selection: $zone.screens) {
                    ForEach(ZoneScreens.allCases, id: \.self) { Text($0.name) }
                }
            }
            .formStyle(.grouped)

            HStack {
                Text("Medidas como 0.4, 25% o 1/3, sin salirse de la pantalla.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Cancelar", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Guardar") {
                    if let editedZone {
                        save(editedZone)
                        dismiss()
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(editedZone == nil)
            }
            .padding([.horizontal, .bottom], 20)
        }
        .frame(width: 460, height: 360)
    }

    private func use(_ template: WindowZone) {
        zone.name = template.name
        x = WindowZone.text(from: template.x)
        y = WindowZone.text(from: template.y)
        width = WindowZone.text(from: template.width)
        height = WindowZone.text(from: template.height)
    }
}
