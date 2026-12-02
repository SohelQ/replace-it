import SwiftUI
import SwiftData

struct ItemDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var item: TrackedItem

    @State private var showingEditor = false
    @State private var showingDeleteAlert = false

    var body: some View {
        List {
            Section {
                header
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
            }

            Section("Schedule") {
                LabeledContent("Repeats", value: Fmt.interval(item.intervalDays))
                LabeledContent(item.intervalDays > 0 ? "Last replaced" : "Acquired", value: Fmt.shortDate(item.lastReplacedAt))
                if let due = item.dueDate {
                    LabeledContent(item.intervalDays > 0 ? "Next due" : "Reaches expiry", value: Fmt.shortDate(due))
                }
                if item.intervalDays > 0 {
                    LabeledContent("Replacements", value: "\(max(item.history.count, 1))")
                }
                if !item.brand.isEmpty {
                    LabeledContent("Brand", value: item.brand)
                }
            }
            .listRowBackground(RowFill())

            if item.isExpiryTracked {
                expirySection
                fitSection
            }

            Section("Notes") {
                TextField("Add a note", text: $item.notes, axis: .vertical)
                    .lineLimit(2...6)
            }
            .listRowBackground(RowFill())

            if item.history.count > 1 {
                Section("History") {
                    ForEach(Array(item.history.sorted(by: >).prefix(8).enumerated()), id: \.offset) { _, date in
                        LabeledContent(Fmt.shortDate(date), value: Fmt.ago(date))
                    }
                }
                .listRowBackground(RowFill())
            }

            Section {
                Button(action: replaceNow) {
                    Label("Replace now", systemImage: "arrow.triangle.2.circlepath")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
                .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                .listRowBackground(Color.clear)
            }

            Section {
                Button("Delete item", role: .destructive) {
                    showingDeleteAlert = true
                }
            }
            .listRowBackground(RowFill())
        }
        .premiumList()
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { showingEditor = true }
            }
        }
        .sheet(isPresented: $showingEditor) {
            ItemEditorView(existing: item)
        }
        .sensoryFeedback(.success, trigger: item.lastReplacedAt)
        .alert("Delete this item?", isPresented: $showingDeleteAlert) {
            Button("Delete", role: .destructive) {
                NotificationScheduler.shared.cancel(for: item)
                context.delete(item)
                try? context.save()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its replacement history will be removed too.")
        }
    }

    private var header: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [item.status.tint.opacity(0.35), .clear], center: .center, startRadius: 0, endRadius: 100))
                    .frame(width: 200, height: 200)
                LifecycleRing(fraction: item.elapsedFraction, tint: item.status.tint, lineWidth: 12)
                    .frame(width: 130, height: 130)
                ItemGlyph(symbol: item.symbolName, tint: item.status.tint, size: 68)
            }
            .frame(height: 150)

            VStack(spacing: 8) {
                StatusPill(text: item.status.title.uppercased(), tint: item.status.tint)
                if let days = item.daysUntilDue {
                    Text(Fmt.due(days))
                        .font(.system(.title2, design: .rounded).weight(.bold))
                }
                Text(item.intervalDays > 0
                     ? "Replaced \(Fmt.ago(item.lastReplacedAt))"
                     : "Added \(Fmt.ago(item.lastReplacedAt))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .card(radius: 28)
    }

    private var expirySection: some View {
        Section {
            if let manufacture = item.manufactureDate {
                LabeledContent("Manufactured", value: Fmt.shortDate(manufacture))
            }
            if let expiry = item.expiryDate {
                LabeledContent("Expires", value: Fmt.shortDate(expiry))
                LabeledContent("Safe life left", value: safeLifeText)
            }
        } header: {
            Text("Expiry")
        } footer: {
            Text("The expiry date is stamped on the shell. Once it passes, the plastic and harness may no longer protect a child in a crash.")
        }
        .listRowBackground(RowFill())
    }

    private var fitSection: some View {
        Section {
            TextField("Child's name (optional)", text: $item.childName)
            LabeledContent("Height (cm)") {
                TextField("cm", value: $item.childHeightCm, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
            }
            LabeledContent("Weight (kg)") {
                TextField("kg", value: $item.childWeightKg, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
            }

            if let fit = item.carSeatFit {
                VStack(alignment: .leading, spacing: 4) {
                    Label(fit.title, systemImage: fit.isOutgrown ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(fit.isOutgrown ? ItemStatus.overdue.tint : ItemStatus.ok.tint)
                    Text(fit.detail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
            }
        } header: {
            Text("Fit check")
        } footer: {
            Text("Height and weight limits differ per seat. Confirm against your seat's label or manual — this is a prompt to check, not a replacement for it.")
        }
        .listRowBackground(RowFill())
    }

    private var safeLifeText: String {
        guard let expiry = item.expiryDate else { return "—" }
        let months = Calendar.current.dateComponents(
            [.month],
            from: Calendar.current.startOfDay(for: .now),
            to: expiry
        ).month ?? 0

        if months < 0 { return "Expired" }
        if months == 0 { return "Under a month" }
        if months < 12 { return "\(months) months" }
        let years = months / 12
        let remainder = months % 12
        return remainder == 0 ? "\(years) years" : "\(years)y \(remainder)m"
    }

    private func replaceNow() {
        item.markReplaced()
        try? context.save()
        let all = (try? context.fetch(FetchDescriptor<TrackedItem>())) ?? []
        WidgetBridge.refresh(from: all)
        Task { await NotificationScheduler.shared.reschedule(for: item) }
    }
}
