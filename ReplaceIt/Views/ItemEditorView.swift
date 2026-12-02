import SwiftUI
import SwiftData

struct ItemEditorView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private let existing: TrackedItem?
    private let preset: ItemPreset?

    @State private var name: String
    @State private var category: ItemCategory
    @State private var symbolName: String
    @State private var repeats: Bool
    @State private var intervalValue: Int
    @State private var intervalUnit: IntervalUnit
    @State private var lastReplacedAt: Date
    @State private var brand: String
    @State private var cost: Double
    @State private var notes: String
    @State private var tracksExpiry: Bool
    @State private var manufactureDate: Date
    @State private var expiryYears: Int
    @State private var childName: String
    @State private var childHeight: Double
    @State private var childWeight: Double

    init(existing: TrackedItem? = nil, preset: ItemPreset? = nil) {
        self.existing = existing
        self.preset = preset

        if let item = existing {
            let best = IntervalUnit.best(for: item.intervalDays)
            _name = State(initialValue: item.name)
            _category = State(initialValue: item.category)
            _symbolName = State(initialValue: item.symbolName)
            _repeats = State(initialValue: item.intervalDays > 0)
            _intervalValue = State(initialValue: best.value)
            _intervalUnit = State(initialValue: best.unit)
            _lastReplacedAt = State(initialValue: item.lastReplacedAt)
            _brand = State(initialValue: item.brand)
            _cost = State(initialValue: item.cost)
            _notes = State(initialValue: item.notes)
            _tracksExpiry = State(initialValue: item.expiryMonths != nil)
            _manufactureDate = State(initialValue: item.manufactureDate ?? .now)
            _expiryYears = State(initialValue: (item.expiryMonths ?? 120) / 12)
            _childName = State(initialValue: item.childName)
            _childHeight = State(initialValue: item.childHeightCm)
            _childWeight = State(initialValue: item.childWeightKg)
        } else {
            let presetDays = preset?.intervalDays ?? 90
            let best = IntervalUnit.best(for: presetDays)
            _name = State(initialValue: preset?.name ?? "")
            _category = State(initialValue: preset?.category ?? .other)
            _symbolName = State(initialValue: preset?.symbol ?? ItemCategory.other.symbol)
            _repeats = State(initialValue: presetDays > 0)
            _intervalValue = State(initialValue: best.value)
            _intervalUnit = State(initialValue: best.unit)
            _lastReplacedAt = State(initialValue: .now)
            _brand = State(initialValue: "")
            _cost = State(initialValue: 0)
            _notes = State(initialValue: preset?.detail ?? "")
            _tracksExpiry = State(initialValue: preset?.expiryMonths != nil)
            _manufactureDate = State(initialValue: .now)
            _expiryYears = State(initialValue: (preset?.expiryMonths ?? 120) / 12)
            _childName = State(initialValue: "")
            _childHeight = State(initialValue: 0)
            _childWeight = State(initialValue: 0)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 10) {
                        ItemGlyph(symbol: symbolName, tint: category.tint, size: 64)
                        Text(name.isEmpty ? "New item" : name)
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .foregroundStyle(name.isEmpty ? .secondary : .primary)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
                }

                Section {
                    TextField("Name", text: $name)
                    Picker("Category", selection: $category) {
                        ForEach(ItemCategory.allCases) { itemCategory in
                            Label(itemCategory.title, systemImage: itemCategory.symbol).tag(itemCategory)
                        }
                    }
                    TextField("Brand (optional)", text: $brand)
                    LabeledContent("Cost each (optional)") {
                        TextField("0", value: $cost, format: .currency(code: Locale.current.currency?.identifier ?? "USD"))
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
                .listRowBackground(RowFill())

                Section {
                    Toggle("Repeats", isOn: $repeats.animation())
                        .tint(.accentColor)
                    if repeats {
                        Stepper(value: $intervalValue, in: 1...99) {
                            HStack {
                                Text("Every")
                                Spacer()
                                Text("\(intervalValue)")
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Picker("Unit", selection: $intervalUnit) {
                            ForEach(IntervalUnit.allCases) { unit in
                                Text(unit.rawValue.capitalized).tag(unit)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    DatePicker("Last replaced", selection: $lastReplacedAt, in: ...Date.now, displayedComponents: .date)
                } header: {
                    Text("Schedule")
                } footer: {
                    if repeats {
                        Text("Next replacement: \(nextDueText)")
                    }
                }
                .listRowBackground(RowFill())

                Section {
                    Toggle("Tracks an expiry date", isOn: $tracksExpiry.animation())
                        .tint(.accentColor)
                    if tracksExpiry {
                        DatePicker("Manufactured", selection: $manufactureDate, in: ...Date.now, displayedComponents: .date)
                        Picker("Safe life", selection: $expiryYears) {
                            Text("6 years").tag(6)
                            Text("8 years").tag(8)
                            Text("10 years").tag(10)
                        }
                    }
                } header: {
                    Text("Expiry")
                } footer: {
                    Text("For anything with a hard end-of-life date, like a car seat. Replace It uses whichever comes first — the interval or the expiry.")
                }
                .listRowBackground(RowFill())

                if tracksExpiry {
                    Section {
                        TextField("Child's name (optional)", text: $childName)
                        LabeledContent("Height (cm)") {
                            TextField("0", value: $childHeight, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                        }
                        LabeledContent("Weight (kg)") {
                            TextField("0", value: $childWeight, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                        }
                    } header: {
                        Text("Fit check")
                    } footer: {
                        Text("Optional. Flags when your child nears common seat height and weight limits.")
                    }
                    .listRowBackground(RowFill())
                }

                Section("Notes") {
                    TextField("Add a note", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                }
                .listRowBackground(RowFill())
            }
            .premiumList()
            .onChange(of: category) { _, newCategory in
                if preset == nil { symbolName = newCategory.symbol }
            }
            .navigationTitle(existing == nil ? "New Item" : "Edit Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private var nextDueText: String {
        let days = intervalUnit.days(intervalValue)
        guard let due = Calendar.current.date(byAdding: .day, value: days, to: lastReplacedAt) else {
            return "—"
        }
        return Fmt.shortDate(due)
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let days = repeats ? intervalUnit.days(intervalValue) : 0

        let item: TrackedItem
        if let existing {
            item = existing
        } else {
            item = TrackedItem(name: trimmed)
            context.insert(item)
        }

        item.name = trimmed
        item.categoryRaw = category.rawValue
        item.symbolName = symbolName
        item.intervalDays = days
        item.lastReplacedAt = lastReplacedAt
        item.brand = brand.trimmingCharacters(in: .whitespaces)
        item.cost = max(cost, 0)
        item.notes = notes
        item.manufactureDate = tracksExpiry ? manufactureDate : nil
        item.expiryMonths = tracksExpiry ? expiryYears * 12 : nil
        item.childName = tracksExpiry ? childName : ""
        item.childHeightCm = tracksExpiry ? childHeight : 0
        item.childWeightKg = tracksExpiry ? childWeight : 0
        if existing == nil || item.history.isEmpty {
            item.history = [lastReplacedAt]
        }

        try? context.save()
        WidgetBridge.refresh(from: (try? context.fetch(FetchDescriptor<TrackedItem>())) ?? [])

        Task {
            await NotificationScheduler.shared.requestAuthorization()
            await NotificationScheduler.shared.reschedule(for: item)
        }

        dismiss()
    }
}
