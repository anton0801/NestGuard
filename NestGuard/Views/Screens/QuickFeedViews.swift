//
//  QuickFeedViews.swift
//  NestGuard — Screens 18 & 23
//
//  Quick Add (new farm entry → care journal) and Feed Planner (portions →
//  stock + purchase forecast).
//

import SwiftUI

// MARK: - Screen 18: New Farm Entry

struct QuickAddView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.presentationMode) private var presentationMode

    @State private var kind: CareKind = .feeding
    @State private var zoneID: UUID? = nil
    @State private var groupID: UUID? = nil
    @State private var detail = ""
    @State private var quantity: Double = 0
    @State private var toastMsg: String?

    var body: some View {
        ScreenScaffold(title: "New Farm Entry", subtitle: "Feeding, water, cleaning, moves or notes",
                       icon: "plus.circle.fill", color: Palette.meadow) {

            VStack(alignment: .leading, spacing: 8) {
                Text("Entry type").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                SegmentedChips(items: CareKind.allCases, label: { $0.label }, selection: $kind, color: kind.color)
            }

            ZonePickerField(zones: store.sortedZones, selection: $zoneID)
            GroupPickerField(groups: store.groups, selection: $groupID)
            NGField(title: "Details", placeholder: "What happened?", text: $detail, systemImage: kind.symbol)

            if kind == .feeding {
                NGNumberField(title: "Feed used", value: $quantity, systemImage: "scalemass.fill", suffix: "kg")
                Text("Feeding entries draw down your feed stock automatically.")
                    .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.tertiary)
            }

            HStack(spacing: 12) {
                PrimaryButton(title: "Save Entry", systemImage: "checkmark", color: settings.accentColor) {
                    // Only leave the screen once the entry is on disk.
                    if save() { presentationMode.wrappedValue.dismiss() }
                }
                PrimaryButton(title: "Add Another", systemImage: "plus", color: Palette.meadowDeep, fill: false) {
                    if save() { reset() }
                }
            }

            if !store.careLogs.isEmpty {
                SectionHeader(title: "Recent entries", systemImage: "clock.arrow.circlepath")
                VStack(spacing: 10) {
                    ForEach(store.careLogs.prefix(8)) { log in
                        HStack(spacing: 12) {
                            IconBadge(systemImage: log.kind.symbol, color: log.kind.color)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(log.detail.isEmpty ? log.kind.label : log.detail)
                                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                                    .foregroundColor(Palette.label).lineLimit(1)
                                Text("\(store.zoneName(log.zoneID)) · \(Fmt.dateTime.string(from: log.date))")
                                    .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.secondary).lineLimit(1)
                            }
                            Spacer(minLength: 4)
                            if let q = log.quantity, q > 0 {
                                TagChip(text: "\(Fmt.num(q)) kg", color: log.kind.color)
                            }
                        }
                        .cardSurface(13)
                        .contextMenu {
                            Button {
                                store.careLogs.removeAll { $0.id == log.id }
                            } label: { Label("Delete", systemImage: "trash") }
                        }
                    }
                }
            }
        }
        .toast($toastMsg)
        .onAppear {
            if zoneID == nil { zoneID = store.sortedZones.first?.id }
        }
    }

    /// Returns false when the entry did not reach disk — the feed drawdown that
    /// `addCareLog` performs is rolled back with it, so the screen stays put.
    private func save() -> Bool {
        var log = CareLog(kind: kind, zoneID: zoneID, groupID: groupID, detail: detail)
        if kind == .feeding && quantity > 0 { log.quantity = quantity }
        let saved = store.commit("Entry saved") { store.addCareLog(log) }
        guard let msg = settings.confirm(saved) else { return false }
        toastMsg = msg
        return true
    }
    private func reset() {
        detail = ""; quantity = 0
    }
}

// MARK: - Screen 23: Feed Portions

struct FeedPlannerView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showForm = false
    @State private var editingID: UUID? = nil
    @State private var draft = FeedPortion()
    @State private var toastMsg: String?

    var body: some View {
        ScreenScaffold(title: "Feed Portions", subtitle: "Plan daily feed and forecast purchases",
                       icon: "fork.knife", color: Palette.straw) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Add Portion", systemImage: "plus", color: Palette.straw) { startNew() }
                PrimaryButton(title: "Update Stock", systemImage: "arrow.down.circle.fill",
                              color: Palette.meadowDeep, fill: false) { updateStock() }
            }

            HStack(spacing: 14) {
                StatTile(value: "\(Fmt.num(store.dailyFeedKg)) kg", label: "Per day", systemImage: "sum", color: Palette.straw)
                StatTile(value: store.feedDaysRemaining.map { "\($0)d" } ?? "—",
                         label: "Feed remaining", systemImage: "calendar", color: store.feedDaysRemaining ?? 99 < 5 ? Palette.danger : Palette.meadow)
            }

            if let days = store.feedDaysRemaining, days < 7 {
                Card {
                    HStack(spacing: 10) {
                        Image(systemName: "cart.fill.badge.plus").foregroundColor(Palette.danger)
                        Text("Reorder feed soon — about \(days) day\(days == 1 ? "" : "s") of stock left at the current plan.")
                            .font(.system(size: 13, weight: .medium, design: .rounded)).foregroundColor(Palette.label)
                    }
                }
            }

            SectionHeader(title: "Portions", subtitle: "\(store.feedPortions.count) groups", systemImage: "list.bullet.rectangle.fill")
            if store.feedPortions.isEmpty {
                Card { EmptyState(systemImage: "fork.knife", title: "No portions yet",
                                  message: "Add a portion per group to plan daily feed.") }
            } else {
                VStack(spacing: 10) { ForEach(store.feedPortions) { row($0) } }
            }
        }
        .toast($toastMsg)
        .sheet(isPresented: $showForm) { form }
    }

    private func row(_ portion: FeedPortion) -> some View {
        HStack(spacing: 12) {
            IconBadge(systemImage: "fork.knife", color: Palette.straw)
            VStack(alignment: .leading, spacing: 2) {
                Text(store.groupName(portion.groupID)).font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.label)
                Text("\(Fmt.num(portion.gramsPerBird)) g × \(portion.birds) birds")
                    .font(.system(size: 13, design: .rounded)).foregroundColor(Palette.secondary)
            }
            Spacer(minLength: 4)
            Text("\(Fmt.num(portion.dailyKg)) kg/d").font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(Palette.straw)
        }
        .cardSurface(13)
        .contextMenu {
            Button { startEdit(portion) } label: { Label("Edit", systemImage: "pencil") }
            Button {
                store.feedPortions.removeAll { $0.id == portion.id }
                toastMsg = store.confirmSave("Portion removed")
            } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func startNew() {
        editingID = nil
        let g = store.groups.first
        draft = FeedPortion(groupID: g?.id, gramsPerBird: 120, birds: g?.count ?? 0)
        showForm = true
    }
    private func startEdit(_ p: FeedPortion) { editingID = p.id; draft = p; showForm = true }
    private func save() {
        let index = editingID.flatMap { id in store.feedPortions.firstIndex { $0.id == id } }
        let saved = store.commit(index == nil ? "Portion added" : "Portion updated") {
            if let i = index { store.feedPortions[i] = draft } else { store.feedPortions.append(draft) }
        }
        guard let msg = settings.confirm(saved) else { return }
        toastMsg = msg
        showForm = false
    }
    private func updateStock() {
        let kg = store.applyFeedPlan()
        guard kg > 0 else { settings.tap(); toastMsg = "Add a portion first"; return }
        if let msg = store.confirmSave("Stock reduced by \(Fmt.num(kg)) kg") {
            settings.success(); toastMsg = msg
        }
    }

    private var form: some View {
        FormSheet(title: editingID == nil ? "Add Portion" : "Edit Portion",
                  onCancel: { showForm = false }, onSave: save) {
            GroupPickerField(groups: store.groups, selection: $draft.groupID)
            NGNumberField(title: "Grams per bird", value: $draft.gramsPerBird, systemImage: "scalemass", suffix: "g")
            Stepper("Birds: \(draft.birds)", value: $draft.birds, in: 0...1000)
                .font(.system(size: 15, weight: .medium, design: .rounded))
            Card {
                HStack {
                    Text("Daily total").font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                    Spacer()
                    Text("\(Fmt.num(draft.dailyKg)) kg").font(.system(size: 18, weight: .bold, design: .rounded)).foregroundColor(Palette.straw)
                }
            }
            Button {
                if let g = store.group(draft.groupID) { draft.birds = g.count }
            } label: {
                Text("Use group count").font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(settings.accentColor)
            }
        }
    }
}
