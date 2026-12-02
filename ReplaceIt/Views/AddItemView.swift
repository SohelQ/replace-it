import SwiftUI
import SwiftData

struct AddItemView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""
    @State private var category: ItemCategory?
    @State private var editingPreset: ItemPreset?
    @State private var showingCustomEditor = false

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    private var grouped: [(category: ItemCategory, presets: [ItemPreset])] {
        let filtered = searchText.isEmpty
            ? ItemPreset.all
            : ItemPreset.all.filter {
                $0.name.localizedStandardContains(searchText) ||
                $0.detail.localizedStandardContains(searchText)
            }
        return ItemCategory.allCases.compactMap { cat in
            guard category == nil || category == cat else { return nil }
            let items = filtered.filter { $0.category == cat }
            return items.isEmpty ? nil : (cat, items)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18, pinnedViews: []) {
                    customCard

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            catChip(nil, "All", "square.grid.2x2.fill", Brand.indigo)
                            ForEach(ItemCategory.allCases) { cat in
                                catChip(cat, cat.title, cat.symbol, cat.tint)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.horizontal, -16)

                    ForEach(grouped, id: \.category.id) { group in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                Circle().fill(group.category.tint.gradient).frame(width: 9, height: 9)
                                    .shadow(color: group.category.tint.opacity(0.7), radius: 4)
                                Text(group.category.title.uppercased())
                                    .font(.caption.weight(.heavy))
                                    .tracking(0.8)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.leading, 4)

                            LazyVGrid(columns: columns, spacing: 12) {
                                ForEach(group.presets) { preset in
                                    Button { editingPreset = preset } label: {
                                        PresetCard(preset: preset)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(AppBackground())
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

    private var customCard: some View {
        Button { showingCustomEditor = true } label: {
            HStack(spacing: 14) {
                ItemGlyph(symbol: "wand.and.stars", tint: Brand.violet, size: 50)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Custom item")
                        .font(.headline)
                    Text("Anything with a lifespan — set your own interval")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.tertiary)
            }
            .foregroundStyle(.primary)
            .padding(14)
            .card(radius: 22)
        }
        .buttonStyle(.plain)
    }

    private func catChip(_ cat: ItemCategory?, _ title: String, _ symbol: String, _ tint: Color) -> some View {
        let selected = category == cat
        return Button {
            category = cat
        } label: {
            HStack(spacing: 6) {
                Image(systemName: symbol).font(.caption.weight(.bold))
                Text(title).font(.subheadline.weight(.semibold))
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .foregroundStyle(selected ? Color.white : Color.primary.opacity(0.75))
            .background {
                if selected {
                    Capsule().fill(LinearGradient(colors: [tint.mix(with: .white, by: 0.2), tint.mix(with: .black, by: 0.2)], startPoint: .top, endPoint: .bottom))
                        .shadow(color: tint.opacity(0.5), radius: 8, y: 4)
                } else {
                    Capsule().fill(.regularMaterial)
                        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
                }
            }
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: selected)
    }
}

private struct PresetCard: View {
    let preset: ItemPreset

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ItemGlyph(symbol: preset.symbol, tint: preset.category.tint, size: 46)
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 3) {
                Text(preset.name)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(preset.scheduleText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 124, alignment: .topLeading)
        .padding(14)
        .card(radius: 22)
    }
}
