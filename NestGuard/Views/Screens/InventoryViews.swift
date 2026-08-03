//
//  InventoryViews.swift
//  NestGuard — Screens 7 & 8
//
//  Supplies shelf (stock + low-stock flags) and Farm Costs (entry + monthly
//  breakdown with custom donut + weekly bars).
//

import SwiftUI

// MARK: - Screen 7: Supplies

struct InventoryShelfView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showForm = false
    @State private var editingID: UUID? = nil
    @State private var draft = InventoryItem()
    @State private var lowOnly = false
    @State private var toastMsg: String?

    private var items: [InventoryItem] {
        let base = store.inventory.sorted { $0.name < $1.name }
        return lowOnly ? base.filter { $0.isLow } : base
    }

    var body: some View {
        ScreenScaffold(title: "Supplies", subtitle: "Feed, bedding, supplements & hardware",
                       icon: "archivebox.fill", color: Palette.clay) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Add Item", systemImage: "plus", color: Palette.clay) { startNew() }
                PrimaryButton(title: lowOnly ? "Show All" : "Low Stock",
                              systemImage: "exclamationmark.triangle.fill",
                              color: Palette.danger, fill: false) {
                    withAnimation { lowOnly.toggle() }; settings.tap()
                }
            }

            HStack(spacing: 14) {
                StatTile(value: "\(store.inventory.count)", label: "Items", systemImage: "shippingbox.fill", color: Palette.clay)
                StatTile(value: "\(store.lowStockItems.count)", label: "Low stock", systemImage: "exclamationmark.triangle.fill",
                         color: store.lowStockItems.isEmpty ? Palette.meadow : Palette.danger)
            }

            if items.isEmpty {
                Card { EmptyState(systemImage: lowOnly ? "checkmark.seal.fill" : "archivebox",
                                  title: lowOnly ? "Nothing low" : "Empty shelf",
                                  message: lowOnly ? "All supplies are above their minimum." : "Add your first supply item.") }
            } else {
                VStack(spacing: 10) { ForEach(items) { row($0) } }
            }
        }
        .toast($toastMsg)
        .sheet(isPresented: $showForm) { form }
    }

    private func row(_ item: InventoryItem) -> some View {
        let idx = store.inventory.firstIndex { $0.id == item.id }
        return VStack(spacing: 10) {
            HStack(spacing: 12) {
                IconBadge(systemImage: item.category.symbol, color: item.isLow ? Palette.danger : Palette.clay)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name).font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(Palette.label)
                    Text("\(item.category.label) · min \(Fmt.num(item.minLevel)) \(item.unit.label)")
                        .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.secondary)
                }
                Spacer(minLength: 4)
                if item.isLow { TagChip(text: "Low", color: Palette.danger, filled: true) }
            }
            HStack(spacing: 12) {
                Button { adjust(idx, -1) } label: {
                    Image(systemName: "minus.circle.fill").font(.system(size: 26)).foregroundColor(Palette.slate)
                }.buttonStyle(PressableStyle(scale: 0.85))
                Text("\(Fmt.num(item.quantity)) \(item.unit.label)")
                    .font(.system(size: 18, weight: .bold, design: .rounded)).foregroundColor(Palette.label)
                    .frame(minWidth: 90)
                Button { adjust(idx, 1) } label: {
                    Image(systemName: "plus.circle.fill").font(.system(size: 26)).foregroundColor(Palette.meadow)
                }.buttonStyle(PressableStyle(scale: 0.85))
                Spacer()
            }
        }
        .cardSurface(14)
        .contextMenu {
            Button { startEdit(item) } label: { Label("Edit", systemImage: "pencil") }
            Button {
                store.inventory.removeAll { $0.id == item.id }
                toastMsg = store.confirmSave("Item removed")
            } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func adjust(_ idx: Int?, _ delta: Double) {
        guard let idx = idx else { return }
        store.inventory[idx].quantity = max(0, store.inventory[idx].quantity + delta)
        settings.tap()
    }
    private func startNew() { editingID = nil; draft = InventoryItem(name: "", category: .feed, quantity: 1, unit: .kg, minLevel: 1); showForm = true }
    private func startEdit(_ item: InventoryItem) { editingID = item.id; draft = item; showForm = true }
    private func save() {
        if draft.name.isEmpty { draft.name = draft.category.label }
        let index = editingID.flatMap { id in store.inventory.firstIndex { $0.id == id } }
        let saved = store.commit(index == nil ? "Item added" : "Item updated") {
            if let i = index { store.inventory[i] = draft } else { store.inventory.append(draft) }
        }
        guard let msg = settings.confirm(saved) else { return }
        toastMsg = msg
        showForm = false
    }

    private var form: some View {
        FormSheet(title: editingID == nil ? "Add Item" : "Edit Item",
                  onCancel: { showForm = false }, onSave: save) {
            NGField(title: "Name", placeholder: "e.g. Layer Feed", text: $draft.name, systemImage: "tag.fill")
            MenuField(title: "Category", systemImage: "square.grid.2x2.fill",
                      options: ItemCategory.allCases, label: { $0.label }, selection: $draft.category)
            HStack(spacing: 12) {
                NGNumberField(title: "Quantity", value: $draft.quantity, systemImage: "number")
                MenuField(title: "Unit", systemImage: "ruler", options: StockUnit.allCases, label: { $0.label }, selection: $draft.unit)
            }
            NGNumberField(title: "Minimum level (low-stock flag)", value: $draft.minLevel, systemImage: "exclamationmark.triangle.fill")
            NGField(title: "Note", placeholder: "Supplier, size…", text: $draft.note, systemImage: "text.alignleft")
        }
    }
}

// MARK: - Screen 8: Farm Costs

struct CostTrackerView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showForm = false
    @State private var editingID: UUID? = nil
    @State private var draft = CostEntry()
    @State private var monthOnly = true
    @State private var toastMsg: String?

    private var entries: [CostEntry] {
        let cal = Calendar.current
        let base = store.costs.sorted { $0.date > $1.date }
        return monthOnly ? base.filter { cal.isDate($0.date, equalTo: Date(), toGranularity: .month) } : base
    }
    private var total: Double { entries.reduce(0) { $0 + $1.amount } }

    var body: some View {
        ScreenScaffold(title: "Farm Costs", subtitle: "Spending by category & week",
                       icon: "dollarsign.circle.fill", color: Palette.straw) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Add Cost", systemImage: "plus", color: Palette.straw) { startNew() }
                PrimaryButton(title: monthOnly ? "View All" : "View Month",
                              systemImage: "calendar", color: Palette.meadowDeep, fill: false) {
                    withAnimation { monthOnly.toggle() }; settings.tap()
                }
            }

            Card {
                VStack(spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(monthOnly ? "This month" : "All time")
                                .font(.system(size: 13, weight: .medium, design: .rounded)).foregroundColor(Palette.secondary)
                            Text(settings.money(total)).font(.system(size: 30, weight: .heavy, design: .rounded))
                                .foregroundColor(Palette.label)
                        }
                        Spacer()
                        let slices = store.costsByCategory(inMonth: monthOnly).map {
                            DonutSlice(value: $0.1, color: $0.0.color, label: $0.0.label)
                        }
                        if !slices.isEmpty {
                            DonutChart(slices: slices, size: 110,
                                       centerTitle: "\(slices.count)", centerSubtitle: "types")
                        }
                    }
                    if !store.costsByCategory(inMonth: monthOnly).isEmpty {
                        VStack(spacing: 6) {
                            ForEach(store.costsByCategory(inMonth: monthOnly), id: \.0) { cat, amount in
                                HStack(spacing: 8) {
                                    Circle().fill(cat.color).frame(width: 9, height: 9)
                                    Text(cat.label).font(.system(size: 13, design: .rounded)).foregroundColor(Palette.label)
                                    Spacer()
                                    Text(settings.money(amount)).font(.system(size: 13, weight: .semibold, design: .rounded))
                                        .foregroundColor(Palette.secondary)
                                }
                            }
                        }
                    }
                }
            }

            SectionHeader(title: "Weekly spend", subtitle: "Last 6 weeks", systemImage: "chart.bar.fill")
            Card {
                BarChart(values: store.costsByWeek(weeks: 6),
                         labels: (0..<6).reversed().map { "−\($0)w" }.map { $0 == "−0w" ? "Now" : $0 },
                         color: Palette.straw)
            }

            SectionHeader(title: "Entries", subtitle: "\(entries.count)", systemImage: "list.bullet")
            if entries.isEmpty {
                Card { EmptyState(systemImage: "dollarsign.circle", title: "No costs", message: "Log a cost to track spending.") }
            } else {
                VStack(spacing: 10) { ForEach(entries) { row($0) } }
            }
        }
        .toast($toastMsg)
        .sheet(isPresented: $showForm) { form }
    }

    private func row(_ entry: CostEntry) -> some View {
        HStack(spacing: 12) {
            IconBadge(systemImage: entry.category.symbol, color: entry.category.color)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.note.isEmpty ? entry.category.label : entry.note)
                    .font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(Palette.label).lineLimit(1)
                Text("\(entry.category.label) · \(Fmt.shortDate.string(from: entry.date))\(entry.groupID != nil ? " · \(store.groupName(entry.groupID))" : "")")
                    .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.secondary).lineLimit(1)
            }
            Spacer(minLength: 4)
            Text(settings.money(entry.amount)).font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(Palette.label)
        }
        .cardSurface(13)
        .contextMenu {
            Button { startEdit(entry) } label: { Label("Edit", systemImage: "pencil") }
            Button {
                store.costs.removeAll { $0.id == entry.id }
                toastMsg = store.confirmSave("Cost removed")
            } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func startNew() { editingID = nil; draft = CostEntry(date: Date(), category: .feed, amount: 0); showForm = true }
    private func startEdit(_ e: CostEntry) { editingID = e.id; draft = e; showForm = true }
    private func save() {
        let index = editingID.flatMap { id in store.costs.firstIndex { $0.id == id } }
        let saved = store.commit(index == nil ? "Cost added" : "Cost updated") {
            if let i = index { store.costs[i] = draft } else { store.costs.insert(draft, at: 0) }
        }
        guard let msg = settings.confirm(saved) else { return }
        toastMsg = msg
        showForm = false
    }

    private var form: some View {
        FormSheet(title: editingID == nil ? "Add Cost" : "Edit Cost",
                  canSave: draft.amount > 0,
                  onCancel: { showForm = false }, onSave: save) {
            NGNumberField(title: "Amount (\(settings.currencySymbol))", value: $draft.amount, systemImage: "dollarsign")
            MenuField(title: "Category", systemImage: "square.grid.2x2.fill",
                      options: CostCategory.allCases, label: { $0.label }, selection: $draft.category)
            GroupPickerField(title: "Group (optional)", groups: store.groups, selection: $draft.groupID)
            VStack(alignment: .leading, spacing: 6) {
                Text("Date").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                DatePicker("", selection: $draft.date, displayedComponents: .date).labelsHidden().accentColor(Palette.straw)
            }
            NGField(title: "Note", placeholder: "What was it for?", text: $draft.note, systemImage: "text.alignleft")
        }
    }
}
