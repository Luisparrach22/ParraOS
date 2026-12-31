import SwiftUI

/// Pestaña Ventanas: cómo se colocan al arrastrarlas, las distribuciones, las zonas propias y el selector.
struct WindowPreferences: View {
    @Bindable var dragger: WindowDragger
    @Bindable var manager: WindowManager
    let shortcuts: GlobalShortcuts
    @Bindable var switcher: WindowSwitcher

    @State private var editedZone: WindowZone?

    var body: some View {
        Form {
            Section {
                Toggle("Colocar al arrastrar a los bordes", isOn: $dragger.isEnabled)
                Toggle("Solo con ⇧ pulsada", isOn: $dragger.needsShift)
                    .disabled(!dragger.isEnabled)
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(dragger.needsShift ? "Sin ⇧ la ventana se mueve sin colocarse." : "Con ⇧ pulsada la ventana se mueve sin colocarse.")
                    Text("Con ⌘ se encaja en el hueco libre. Al cambiar de tamaño con ⌘ una ventana pegada a otra, cambian las dos.")
                    if dragger.isEnabled, Self.isMacOSTilingEnabled {
                        Text("macOS también coloca ventanas en los bordes. Para que no se mezclen, desactívalo en Ajustes del Sistema → Escritorio y Dock.")
                            .foregroundStyle(Color.appAmber)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Section {
                Toggle(isOn: $manager.suggestsWindows) {
                    Text("Proponer otra ventana para el hueco")
                    Text("Al colocar una a la izquierda o a la derecha, sale la lista de las demás.")
                }
            }

            Section {
                if manager.layouts.isEmpty {
                    Text("No hay ninguna guardada")
                        .foregroundStyle(.secondary)
                }
                ForEach($manager.layouts) { layoutRow($0) }
            } header: {
                Text("Distribuciones")
            } footer: {
                Text("Con las ventanas a tu gusto, pulsa \(shortcuts.shortcuts[.saveLayout]?.text ?? "el atajo que pongas en Atajos") para guardar su sitio. Al recuperarlo se colocan las de las apps abiertas.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                ForEach(manager.zones) { row($0) }
                Button("Añadir zona…") {
                    editedZone = WindowZone(name: "", x: 0, y: 0, width: 0.5, height: 1)
                }
            } header: {
                Text("Zonas propias")
            } footer: {
                Text("También salen al arrastrar al borde que tocan. Si varias comparten atajo, cada pulsación pasa a la siguiente.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                AppListView(apps: $switcher.excludedApps)
            } header: {
                Text("Apps sin pestañas en el selector")
            } footer: {
                Text("Añade aquí las que tarden o no enseñen bien sus pestañas al buscar.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .sheet(item: $editedZone) { zone in
            let index = manager.zones.firstIndex { $0.id == zone.id }
            ZoneEditor(zone: zone, isNew: index == nil) { newZone in
                if let index {
                    manager.zones[index] = newZone
                } else {
                    manager.zones.append(newZone)
                }
            }
        }
    }

    private func layoutRow(_ layout: Binding<WindowLayout>) -> some View {
        let value = layout.wrappedValue

        return HStack {
            VStack(alignment: .leading) {
                TextField("Nombre", text: layout.name)
                    .labelsHidden()
                    .textFieldStyle(.plain)
                Text(value.appNames)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                shortcutError(value.shortcut)
            }
            Spacer()
            ShortcutButton(id: value.id.uuidString, shortcut: value.shortcut, shortcuts: shortcuts) { shortcut in
                // Se busca otra vez por si se ha borrado mientras se grababa el atajo.
                if let index = manager.layouts.firstIndex(where: { $0.id == value.id }) {
                    manager.layouts[index].shortcut = shortcut
                }
            }
            Button("Colocar") { manager.apply(value) }
            Button {
                manager.layouts.removeAll { $0.id == value.id }
            } label: {
                Image(systemName: "minus.circle.fill")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("Borrar la distribución")
        }
    }

    /// Aviso de que el atajo no se ha podido registrar.
    @ViewBuilder
    private func shortcutError(_ shortcut: Shortcut?) -> some View {
        if let shortcut, shortcuts.failedZoneShortcuts.contains(shortcut), shortcuts.recordingID == nil {
            Text("Ya lo usa otra app")
                .font(.caption)
                .foregroundStyle(Color.appRed)
        }
    }

    private func row(_ zone: WindowZone) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(zone.name)
                Text("\(WindowZone.text(from: zone.width)) × \(WindowZone.text(from: zone.height)) · \(zone.screens.name)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                shortcutError(zone.shortcut)
            }
            Spacer()
            ShortcutButton(id: zone.id.uuidString, shortcut: zone.shortcut, shortcuts: shortcuts) { shortcut in
                if let index = manager.zones.firstIndex(where: { $0.id == zone.id }) {
                    manager.zones[index].shortcut = shortcut
                }
            }
            Button {
                editedZone = zone
            } label: {
                Image(systemName: "pencil")
            }
            .buttonStyle(.plain)
            .help("Editar la zona")
            Button {
                manager.zones.removeAll { $0.id == zone.id }
            } label: {
                Image(systemName: "minus.circle.fill")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("Borrar la zona")
        }
    }

    /// Ajuste de macOS "Arrastra las ventanas a los bordes de la pantalla". Si nunca se ha tocado, está activado.
    private static var isMacOSTilingEnabled: Bool {
        UserDefaults(suiteName: "com.apple.WindowManager")?.object(forKey: "EnableTilingByEdgeDrag") as? Bool ?? true
    }
}
