//
//  SetupViews.swift
//  NestGuard — Screens 19 & 20
//
//  Bird Groups builder and Farm Zones manager (the backbone of filters,
//  analytics, routes and checklists).
//

import SwiftUI

// MARK: - Screen 19: Bird Groups

struct GroupBuilderView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showForm = false
    @State private var showCounts = false
    @State private var editingID: UUID? = nil
    @State private var draft = BirdGroup(name: "")
    @State private var toastMsg: String?

    var body: some View {
        ScreenScaffold(title: "Bird Groups", subtitle: "Counts, types & colour markers",
                       icon: "bird.fill", color: Palette.straw) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Create Group", systemImage: "plus", color: Palette.straw) { startNew() }
                PrimaryButton(title: "Edit Count", systemImage: "plusminus.circle",
                              color: Palette.meadowDeep, fill: false) {
                    if store.groups.isEmpty { startNew() } else { showCounts = true }
                }
            }

            HStack(spacing: 14) {
                StatTile(value: "\(store.totalBirds)", label: "Total birds", systemImage: "sum", color: Palette.straw)
                StatTile(value: "\(store.groups.count)", label: "Groups", systemImage: "square.stack.3d.up.fill", color: Palette.meadow)
            }

            if store.groups.isEmpty {
                Card { EmptyState(systemImage: "bird", title: "No groups yet", message: "Create a group to track counts and filters.") }
            } else {
                VStack(spacing: 10) { ForEach(store.groups) { row($0) } }
            }
        }
        .toast($toastMsg)
        .sheet(isPresented: $showForm) { form }
        .sheet(isPresented: $showCounts) { countEditor }
    }

    private func row(_ group: BirdGroup) -> some View {
        let idx = store.groups.firstIndex { $0.id == group.id }
        return HStack(spacing: 12) {
            ZStack {
                Circle().fill(group.color.opacity(0.2)).frame(width: 44, height: 44)
                Image(systemName: group.type.symbol).foregroundColor(group.color).font(.system(size: 18, weight: .semibold))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(group.name).font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(Palette.label)
                Text("\(group.type.label) · \(store.zoneName(group.zoneID))")
                    .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.secondary)
            }
            Spacer(minLength: 4)
            HStack(spacing: 8) {
                Button { adjust(idx, -1) } label: { Image(systemName: "minus.circle.fill").font(.system(size: 22)).foregroundColor(Palette.slate) }
                    .buttonStyle(PressableStyle(scale: 0.85))
                Text("\(group.count)").font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.label).frame(minWidth: 34)
                Button { adjust(idx, 1) } label: { Image(systemName: "plus.circle.fill").font(.system(size: 22)).foregroundColor(Palette.meadow) }
                    .buttonStyle(PressableStyle(scale: 0.85))
            }
        }
        .cardSurface(13)
        .contextMenu {
            Button { startEdit(group) } label: { Label("Edit", systemImage: "pencil") }
            Button {
                store.groups.removeAll { $0.id == group.id }
                toastMsg = store.confirmSave("Group deleted")
            } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func adjust(_ idx: Int?, _ delta: Int) {
        guard let idx = idx else { return }
        store.groups[idx].count = max(0, store.groups[idx].count + delta); settings.tap()
    }
    private func startNew() {
        editingID = nil
        draft = BirdGroup(name: "", type: .hen, count: 1, zoneID: store.sortedZones.first?.id, colorHex: "E0A92E")
        showForm = true
    }
    private func startEdit(_ g: BirdGroup) { editingID = g.id; draft = g; showForm = true }
    private func save() {
        if draft.name.isEmpty { draft.name = draft.type.label }
        let index = editingID.flatMap { id in store.groups.firstIndex { $0.id == id } }
        let saved = store.commit(index == nil ? "Group created" : "Group updated") {
            if let i = index { store.groups[i] = draft } else { store.groups.append(draft) }
        }
        // Nothing was written: keep the form open with the draft intact.
        guard let msg = settings.confirm(saved) else { return }
        toastMsg = msg
        showForm = false
    }

    private var form: some View {
        FormSheet(title: editingID == nil ? "Create Group" : "Edit Group",
                  onCancel: { showForm = false }, onSave: save) {
            NGField(title: "Name", placeholder: "e.g. Brown Layers", text: $draft.name, systemImage: "textformat")
            MenuField(title: "Type", systemImage: "bird.fill", options: BirdType.allCases, label: { $0.label }, selection: $draft.type)
            Stepper("Count: \(draft.count)", value: $draft.count, in: 0...5000)
                .font(.system(size: 15, weight: .medium, design: .rounded))
            ZonePickerField(zones: store.sortedZones, selection: $draft.zoneID)
            ColorPickerStrip(selection: $draft.colorHex)
            NGField(title: "Note", placeholder: "Breed, age…", text: $draft.note, systemImage: "text.alignleft")
        }
    }

    private var countEditor: some View {
        FormSheet(title: "Edit Counts", saveTitle: "Done", onCancel: { showCounts = false }, onSave: { showCounts = false }) {
            ForEach(store.groups) { g in
                if let idx = store.groups.firstIndex(where: { $0.id == g.id }) {
                    HStack(spacing: 12) {
                        Circle().fill(g.color).frame(width: 14, height: 14)
                        Text(g.name).font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(Palette.label)
                        Spacer()
                        Stepper("\(store.groups[idx].count)", value: $store.groups[idx].count, in: 0...5000)
                            .labelsHidden()
                        Text("\(store.groups[idx].count)").font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(Palette.label).frame(minWidth: 40)
                    }
                    .cardSurface(13)
                }
            }
        }
    }
}

// MARK: - Screen 20: Farm Zones

struct CoopZonesView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showForm = false
    @State private var reorder = false
    @State private var editingID: UUID? = nil
    @State private var draft = Zone(name: "")
    @State private var toastMsg: String?

    private func groupCount(_ zone: Zone) -> Int { store.groups.filter { $0.zoneID == zone.id }.count }

    var body: some View {
        ScreenScaffold(title: "Farm Zones", subtitle: "Coops, yard, aviary, quarantine & transit",
                       icon: "map.fill", color: Palette.meadow) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Add Zone", systemImage: "plus", color: Palette.meadow) { startNew() }
                PrimaryButton(title: reorder ? "Done Reorder" : "Reorder Zones",
                              systemImage: "arrow.up.arrow.down", color: Palette.meadowDeep, fill: false) {
                    withAnimation { reorder.toggle() }; settings.tap()
                }
            }

            if store.zones.isEmpty {
                Card { EmptyState(systemImage: "map", title: "No zones", message: "Add a zone to anchor your records.") }
            } else {
                VStack(spacing: 10) {
                    ForEach(Array(store.sortedZones.enumerated()), id: \.element.id) { pos, zone in
                        row(zone, position: pos)
                    }
                }
            }
        }
        .toast($toastMsg)
        .sheet(isPresented: $showForm) { form }
    }

    private func row(_ zone: Zone, position: Int) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(zone.color.opacity(0.18)).frame(width: 44, height: 44)
                Image(systemName: zone.kind.symbol).foregroundColor(zone.color).font(.system(size: 18, weight: .semibold))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(zone.name).font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(Palette.label)
                Text("\(zone.kind.label) · \(groupCount(zone)) group\(groupCount(zone) == 1 ? "" : "s")")
                    .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.secondary)
            }
            Spacer(minLength: 4)
            if reorder {
                HStack(spacing: 6) {
                    Button { move(position, by: -1) } label: { Image(systemName: "chevron.up.circle.fill").font(.system(size: 24)).foregroundColor(Palette.slate) }
                        .disabled(position == 0)
                    Button { move(position, by: 1) } label: { Image(systemName: "chevron.down.circle.fill").font(.system(size: 24)).foregroundColor(Palette.slate) }
                        .disabled(position == store.zones.count - 1)
                }
            } else {
                Circle().fill(zone.color).frame(width: 14, height: 14)
            }
        }
        .cardSurface(13)
        .contextMenu {
            Button { startEdit(zone) } label: { Label("Edit", systemImage: "pencil") }
            Button {
                store.zones.removeAll { $0.id == zone.id }; reindex()
                toastMsg = store.confirmSave("Zone deleted")
            } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func move(_ position: Int, by offset: Int) {
        var ordered = store.sortedZones
        let new = position + offset
        guard new >= 0 && new < ordered.count else { return }
        ordered.swapAt(position, new)
        for (i, var z) in ordered.enumerated() {
            z.order = i
            if let idx = store.zones.firstIndex(where: { $0.id == z.id }) { store.zones[idx].order = i }
        }
        settings.tap()
    }
    private func reindex() {
        for (i, z) in store.sortedZones.enumerated() {
            if let idx = store.zones.firstIndex(where: { $0.id == z.id }) { store.zones[idx].order = i }
        }
    }
    private func startNew() {
        editingID = nil
        draft = Zone(name: "", kind: .coop, order: store.zones.count, colorHex: "4C8C5A")
        showForm = true
    }
    private func startEdit(_ z: Zone) { editingID = z.id; draft = z; showForm = true }
    private func save() {
        if draft.name.isEmpty { draft.name = draft.kind.label }
        let index = editingID.flatMap { id in store.zones.firstIndex { $0.id == id } }
        let saved = store.commit(index == nil ? "Zone added" : "Zone updated") {
            if let i = index { store.zones[i] = draft } else { store.zones.append(draft) }
        }
        guard let msg = settings.confirm(saved) else { return }
        toastMsg = msg
        showForm = false
    }

    private var form: some View {
        FormSheet(title: editingID == nil ? "Add Zone" : "Edit Zone",
                  onCancel: { showForm = false }, onSave: save) {
            NGField(title: "Name", placeholder: "e.g. Main Coop", text: $draft.name, systemImage: "textformat")
            MenuField(title: "Type", systemImage: "mappin.circle.fill", options: ZoneKind.allCases, label: { $0.label }, selection: $draft.kind)
            ColorPickerStrip(selection: $draft.colorHex)
            NGField(title: "Note", placeholder: "What's here?", text: $draft.note, systemImage: "text.alignleft")
        }
    }
}
