import SwiftUI

/// Pestaña Limpieza: analiza las carpetas que se pueden vaciar y mueve a la Papelera las elegidas.
struct DiskCleanPreferences: View {
    @Bindable var cleaner: DiskCleaner

    @State private var isConfirming = false
    @State private var name = ""
    @State private var path = ""
    @State private var category = CleanCategory.other
    @State private var problem: String?

    var body: some View {
        Form {
            ForEach(CleanCategory.allCases, id: \.self) { category in
                let targets = cleaner.targets.filter { $0.category == category }
                if !targets.isEmpty {
                    Section(category.name) {
                        ForEach(targets) { row($0) }
                    }
                }
            }

            Section {
                HStack {
                    Button("Analizar") {
                        Task { await cleaner.analyze() }
                    }
                    Button("Mover a la Papelera…") { isConfirming = true }
                        .disabled(cleaner.selectedSize == 0)
                    if cleaner.isWorking {
                        ProgressView()
                            .controlSize(.small)
                    }
                    Spacer()
                    Text(Formatters.fileSize(cleaner.selectedSize))
                        .foregroundStyle(.secondary)
                }
                .disabled(cleaner.isWorking)

                if !cleaner.failedItems.isEmpty {
                    Text("No se han podido mover: \(cleaner.failedItems.joined(separator: ", "))")
                        .foregroundStyle(Color.appRed)
                        .lineLimit(3)
                }
            } footer: {
                Text("El espacio se libera al vaciar la Papelera. Los archivos de Apple no se tocan.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                TextField("Nombre", text: $name)
                TextField("Ruta", text: $path, prompt: Text("~/Downloads/*.tmp"))
                Picker("Categoría", selection: $category) {
                    ForEach(CleanCategory.allCases, id: \.self) { Text($0.name) }
                }
                Button("Añadir", action: add)
                    .disabled(name.isEmpty || path.isEmpty)
                if let problem {
                    Text(problem)
                        .foregroundStyle(Color.appRed)
                }
            } header: {
                Text("Añadir una ruta")
            } footer: {
                Text("De una carpeta se limpia todo lo que tiene dentro. Con * se eligen archivos por su nombre.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .confirmationDialog("¿Mover \(Formatters.fileSize(cleaner.selectedSize)) a la Papelera?", isPresented: $isConfirming) {
            Button("Mover a la Papelera", role: .destructive) {
                Task { await cleaner.clean() }
            }
        } message: {
            Text("Cierra antes las apps que tengas abiertas: pueden estar usando esos archivos.")
        }
    }

    private func row(_ target: CleanTarget) -> some View {
        HStack {
            Toggle(isOn: Binding(
                get: { cleaner.selected.contains(target.id) },
                set: { isOn in
                    if isOn {
                        cleaner.selected.insert(target.id)
                    } else {
                        cleaner.selected.remove(target.id)
                    }
                }
            )) {
                Text(target.name)
                Text(target.path)
                if let unreadable = cleaner.results[target.id]?.unreadable, !unreadable.isEmpty {
                    Text("Sin permiso para leer: \(unreadable.joined(separator: ", "))")
                        .foregroundStyle(Color.appAmber)
                        .lineLimit(2)
                }
            }
            .toggleStyle(.checkbox)
            .disabled(cleaner.isWorking || cleaner.results[target.id]?.items.isEmpty != false)

            Spacer()
            if let result = cleaner.results[target.id] {
                Text(Formatters.fileSize(result.size))
                    .foregroundStyle(.secondary)
            }
            if !CleanTarget.builtIn.contains(where: { $0.id == target.id }) {
                Button {
                    cleaner.remove(target)
                } label: {
                    Image(systemName: "minus.circle.fill")
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .disabled(cleaner.isWorking)
                .help("Quitar de la lista")
            }
        }
    }

    private func add() {
        problem = cleaner.add(CleanTarget(name: name, path: path, category: category))
        if problem == nil {
            name = ""
            path = ""
        }
    }
}
