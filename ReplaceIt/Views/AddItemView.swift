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
                LazyVStack(alignment: .leading, spacing: 16) {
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
                                Text("\(group.presets.count)")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.leading, 4)

                            LazyVGrid(columns: columns, spacing: 12) {
                                ForEach(group.presets) { preset in
                                    Button { editingPreset = preset } label: {
                                        PresetCard(preset: preset)
                                    }
                                    .buttonStyle(PressableCardStyle())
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
                ItemGlyph(symbol: "wand.and.stars", tint: Color(hex: 0xB79BFF), size: 54)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Create custom item")
                        .font(.headline)
                    Text("Anything with a lifespan — you set the interval")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                }
                Spacer(minLength: 4)
                Image(systemName: "plus")
                    .font(.system(size: 15, weight: .heavy))
                    .frame(width: 34, height: 34)
                    .background(.white.opacity(0.22), in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.4), lineWidth: 1))
            }
            .foregroundStyle(.white)
            .padding(16)
            .background {
                let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
                shape.fill(Brand.gradient)
                    .overlay(alignment: .topTrailing) {
                        Circle().fill(.white.opacity(0.13)).frame(width: 150, height: 150).offset(x: 40, y: -70)
                    }
                    .overlay(alignment: .bottomLeading) {
                        Circle().fill(Brand.cyan.opacity(0.28)).frame(width: 120, height: 120).blur(radius: 22).offset(x: -30, y: 50)
                    }
                    .clipShape(shape)
                    .overlay { shape.fill(LinearGradient(colors: [.white.opacity(0.26), .clear], startPoint: .top, endPoint: .center)) }
                    .overlay { shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.7), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom), lineWidth: 1.2) }
                    .shadow(color: Brand.indigo.opacity(0.45), radius: 18, y: 10)
            }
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
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                ItemGlyph(symbol: preset.symbol, tint: preset.category.tint, size: 44)
                Spacer(minLength: 0)
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(preset.category.tint)
                    .frame(width: 24, height: 24)
                    .background(preset.category.tint.opacity(0.14), in: Circle())
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(preset.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(preset.scheduleText)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(preset.category.tint.mix(with: .black, by: 0.25))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(preset.category.tint.opacity(0.14), in: Capsule())
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .padding(14)
        .card(radius: 22)
    }
}

/// Subtle press-in for tappable cards.
struct PressableCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.75), value: configuration.isPressed)
    }
}
