import SwiftUI
import SwiftData

struct AddItemView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""
    @State private var editingPreset: ItemPreset?
    @State private var showingCustomEditor = false

    private var grouped: [(category: ItemCategory, presets: [ItemPreset])] {
        let filtered: [ItemPreset]
        if searchText.isEmpty {
            filtered = ItemPreset.all
        } else {
            filtered = ItemPreset.all.filter {
                $0.name.localizedStandardContains(searchText) ||
                $0.detail.localizedStandardContains(searchText)
            }
        }

        return ItemCategory.allCases.compactMap { category in
            let items = filtered.filter { $0.category == category }
            return items.isEmpty ? nil : (category, items)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        showingCustomEditor = true
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Custom item")
                                    .foregroundStyle(.primary)
                                Text("Anything with a lifespan")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "square.and.pencil")
                        }
                    }
                }

                ForEach(grouped, id: \.category.id) { group in
                    Section(group.category.title) {
                        ForEach(group.presets) { preset in
                            Button {
                                editingPreset = preset
                            } label: {
                                PresetRow(preset: preset)
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Add Item")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search presets"
            )
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $editingPreset) { preset in
                ItemEditorView(preset: preset)
            }
            .sheet(isPresented: $showingCustomEditor) {
                ItemEditorView()
            }
            #if DEBUG
            .onAppear {
                if let term = DemoSeed.presetSearch, searchText.isEmpty {
                    searchText = term
                }
                if DemoSeed.hasFlag("-demo-edit"), editingPreset == nil,
                   let id = DemoSeed.editPresetID {
                    editingPreset = ItemPreset.all.first { $0.id == id }
                }
            }
            #endif
        }
    }
}

private struct PresetRow: View {
    let preset: ItemPreset

    var body: some View {
        HStack(spacing: 12) {
            ItemGlyph(symbol: preset.symbol, tint: .accentColor, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(preset.name)
                    .foregroundStyle(.primary)
                Text(preset.scheduleText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
