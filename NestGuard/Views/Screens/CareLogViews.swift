//
//  CareLogViews.swift
//  NestGuard — Screens 2, 3, 4, 22
//
//  Water & Heat, Health Observation, Cleaning Schedule, Daily Care Checklist.
//  Every button, toggle and field writes through to the DataStore.
//

import SwiftUI

// MARK: - Screen 2: Water & Heat Notes

struct WaterLogView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showForm = false
    @State private var editingID: UUID? = nil
    @State private var draft = WaterLog()
    @State private var tempDisplay: Double = 18
    @State private var toastMsg: String?

    private var logs: [WaterLog] { store.waterLogs.sorted { $0.date > $1.date } }

    var body: some View {
        ScreenScaffold(title: "Water & Heat Notes", subtitle: "Drinkers, temperature & ventilation",
                       icon: "drop.fill", color: Palette.sky) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Log Check", systemImage: "checkmark.circle", color: Palette.sky) { startNew(alert: false) }
                PrimaryButton(title: "Add Alert", systemImage: "exclamationmark.triangle.fill",
                              color: Palette.danger, fill: false) { startNew(alert: true) }
            }

            if let latest = logs.first {
                HStack(spacing: 14) {
                    StatTile(value: "\(Fmt.num(settings.displayTemperature(latest.temperatureC)))\(settings.temperatureUnit)",
                             label: "Latest temp", systemImage: "thermometer.medium", color: Palette.clay)
                    StatTile(value: "\(store.waterLogs.filter { $0.isAlert }.count)",
                             label: "Open alerts", systemImage: "exclamationmark.triangle.fill", color: Palette.danger)
                }
            }

            if logs.isEmpty {
                Card { EmptyState(systemImage: "drop", title: "No checks yet",
                                  message: "Log a water and heat check to spot problems early.") }
            } else {
                SectionHeader(title: "Check history", systemImage: "clock.arrow.circlepath")
                VStack(spacing: 10) {
                    ForEach(logs) { log in row(log) }
                }
            }
        }
        .toast($toastMsg)
        .sheet(isPresented: $showForm) { form }
    }

    private func row(_ log: WaterLog) -> some View {
        HStack(spacing: 12) {
            IconBadge(systemImage: log.isAlert ? "exclamationmark.triangle.fill" : "drop.fill",
                      color: log.isAlert ? Palette.danger : Palette.sky)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(store.zoneName(log.zoneID)).font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(Palette.label)
                    Text("· \(Fmt.num(settings.displayTemperature(log.temperatureC)))\(settings.temperatureUnit)")
                        .font(.system(size: 14, design: .rounded)).foregroundColor(Palette.secondary)
                }
                Text(Fmt.dateTime.string(from: log.date)).font(.system(size: 12, design: .rounded))
                    .foregroundColor(Palette.tertiary)
                if !log.note.isEmpty {
                    Text(log.note).font(.system(size: 13, design: .rounded))
                        .foregroundColor(Palette.secondary).lineLimit(2)
                }
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 6) {
                TagChip(text: log.ventilation.label, color: log.ventilation.color)
                Image(systemName: log.waterOK ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundColor(log.waterOK ? Palette.meadow : Palette.danger)
            }
        }
        .cardSurface(13)
        .contextMenu {
            Button { startEdit(log) } label: { Label("Edit", systemImage: "pencil") }
            Button {
                store.waterLogs.removeAll { $0.id == log.id }
                toastMsg = store.confirmSave("Check deleted")
            } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func startNew(alert: Bool) {
        editingID = nil
        draft = WaterLog(zoneID: store.sortedZones.first?.id, isAlert: alert)
        if alert { draft.note = "Needs attention" }
        tempDisplay = settings.displayTemperature(draft.temperatureC)
        showForm = true
    }
    private func startEdit(_ log: WaterLog) {
        editingID = log.id; draft = log
        tempDisplay = settings.displayTemperature(log.temperatureC)
        showForm = true
    }
    private func save() {
        draft.temperatureC = settings.storeTemperature(fromDisplay: tempDisplay)
        let index = editingID.flatMap { id in store.waterLogs.firstIndex { $0.id == id } }
        let added = draft.isAlert ? "Alert added" : "Check logged"
        let saved = store.commit(index == nil ? added : "Check updated") {
            if let i = index { store.waterLogs[i] = draft } else { store.waterLogs.insert(draft, at: 0) }
        }
        guard let msg = settings.confirm(saved) else { return }
        toastMsg = msg
        showForm = false
    }

    private var form: some View {
        FormSheet(title: editingID == nil ? (draft.isAlert ? "New Alert" : "Log Check") : "Edit Check",
                  onCancel: { showForm = false }, onSave: save) {
            ZonePickerField(zones: store.sortedZones, selection: $draft.zoneID)
            VStack(alignment: .leading, spacing: 8) {
                Text("Ventilation").font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.secondary)
                SegmentedChips(items: VentLevel.allCases, label: { $0.label },
                               selection: $draft.ventilation, color: Palette.sky)
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Temperature: \(Fmt.num(tempDisplay))\(settings.temperatureUnit)")
                    .font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                Slider(value: $tempDisplay,
                       in: settings.units == .metric ? -10...45 : 14...113, step: 1)
                    .accentColor(Palette.clay)
            }
            Toggle(isOn: $draft.waterOK) {
                Text("Drinkers full & clean").font(.system(size: 15, weight: .semibold, design: .rounded))
            }.toggleStyle(SwitchToggleStyle(tint: Palette.meadow))
            NGField(title: "Drinker condition", placeholder: "Clean / algae / frozen…",
                    text: $draft.drinkerCondition, systemImage: "drop.triangle.fill")
            NGField(title: "Note", placeholder: "Anything to flag", text: $draft.note, systemImage: "text.alignleft")
            Toggle(isOn: $draft.isAlert) {
                Text("Mark as alert").font(.system(size: 15, weight: .semibold, design: .rounded))
            }.toggleStyle(SwitchToggleStyle(tint: Palette.danger))
        }
    }
}

// MARK: - Screen 3: Observation Log

struct HealthObservationView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showForm = false
    @State private var editingID: UUID? = nil
    @State private var draft = HealthObservation()
    @State private var toastMsg: String?

    private var items: [HealthObservation] { store.observations.sorted { $0.date > $1.date } }

    var body: some View {
        ScreenScaffold(title: "Observation Log", subtitle: "Activity, appetite & appearance — no diagnoses",
                       icon: "eye.fill", color: Palette.berry) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Add Symptom", systemImage: "plus", color: Palette.berry) { startNew(flag: false) }
                PrimaryButton(title: "Flag Group", systemImage: "flag.fill",
                              color: Palette.danger, fill: false) { startNew(flag: true) }
            }

            if !store.flaggedObservations.isEmpty {
                SectionHeader(title: "Flagged for recheck",
                              subtitle: "\(store.flaggedObservations.count) open", systemImage: "flag.fill")
                VStack(spacing: 10) { ForEach(store.flaggedObservations) { row($0) } }
            }

            SectionHeader(title: "History", systemImage: "clock.arrow.circlepath")
            if items.isEmpty {
                Card { EmptyState(systemImage: "eye", title: "No observations",
                                  message: "Record how the flock looks and behaves.") }
            } else {
                VStack(spacing: 10) { ForEach(items) { row($0) } }
            }
        }
        .toast($toastMsg)
        .sheet(isPresented: $showForm) { form }
    }

    private func row(_ obs: HealthObservation) -> some View {
        HStack(spacing: 12) {
            IconBadge(systemImage: obs.flagged ? "flag.fill" : "eye.fill",
                      color: obs.flagged ? Palette.danger : Palette.berry)
            VStack(alignment: .leading, spacing: 3) {
                Text(store.groupName(obs.groupID)).font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.label)
                HStack(spacing: 6) {
                    levelChip("Activity", obs.activity)
                    levelChip("Appetite", obs.appetite)
                }
                if !obs.symptom.isEmpty {
                    Text(obs.symptom).font(.system(size: 13, design: .rounded))
                        .foregroundColor(Palette.secondary).lineLimit(2)
                }
                Text(Fmt.dateTime.string(from: obs.date)).font(.system(size: 11, design: .rounded))
                    .foregroundColor(Palette.tertiary)
            }
            Spacer(minLength: 4)
        }
        .cardSurface(13)
        .contextMenu {
            Button { toggleFlag(obs) } label: {
                Label(obs.flagged ? "Resolve flag" : "Flag group",
                      systemImage: obs.flagged ? "flag.slash" : "flag")
            }
            Button { startEdit(obs) } label: { Label("Edit", systemImage: "pencil") }
            Button {
                store.observations.removeAll { $0.id == obs.id }
                toastMsg = store.confirmSave("Observation deleted")
            } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func levelChip(_ name: String, _ level: ObsLevel) -> some View {
        Text("\(name): \(level.label)")
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .padding(.horizontal, 8).padding(.vertical, 4)
            .foregroundColor(level.isConcern ? Palette.danger : Palette.meadowDeep)
            .background((level.isConcern ? Palette.danger : Palette.meadow).opacity(0.14))
            .clipShape(Capsule())
    }

    private func toggleFlag(_ obs: HealthObservation) {
        guard let idx = store.observations.firstIndex(where: { $0.id == obs.id }) else { return }
        store.observations[idx].flagged.toggle()
        settings.tap()
        toastMsg = store.confirmSave(store.observations[idx].flagged ? "Flagged" : "Flag resolved")
    }
    private func startNew(flag: Bool) {
        editingID = nil
        draft = HealthObservation(groupID: store.groups.first?.id,
                                  zoneID: store.sortedZones.first?.id, flagged: flag)
        showForm = true
    }
    private func startEdit(_ obs: HealthObservation) { editingID = obs.id; draft = obs; showForm = true }
    private func save() {
        let index = editingID.flatMap { id in store.observations.firstIndex { $0.id == id } }
        let saved = store.commit(index == nil ? "Observation added" : "Observation updated") {
            if let i = index { store.observations[i] = draft } else { store.observations.insert(draft, at: 0) }
        }
        guard let msg = settings.confirm(saved) else { return }
        toastMsg = msg
        showForm = false
    }

    private var form: some View {
        FormSheet(title: editingID == nil ? "New Observation" : "Edit Observation",
                  onCancel: { showForm = false }, onSave: save) {
            GroupPickerField(groups: store.groups, selection: $draft.groupID)
            ZonePickerField(zones: store.sortedZones, selection: $draft.zoneID)
            levelPicker("Activity", $draft.activity)
            levelPicker("Appetite", $draft.appetite)
            NGField(title: "Appearance", placeholder: "Bright / dull / fluffed…",
                    text: $draft.appearance, systemImage: "sparkles")
            NGField(title: "Symptom or note", placeholder: "What did you notice?",
                    text: $draft.symptom, systemImage: "text.alignleft")
            Toggle(isOn: $draft.flagged) {
                Text("Flag for recheck").font(.system(size: 15, weight: .semibold, design: .rounded))
            }.toggleStyle(SwitchToggleStyle(tint: Palette.danger))
        }
    }
    private func levelPicker(_ title: String, _ binding: Binding<ObsLevel>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
            SegmentedChips(items: ObsLevel.allCases, label: { $0.label }, selection: binding, color: Palette.berry)
        }
    }
}

// MARK: - Screen 4: Clean Plan

struct CleaningScheduleView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showForm = false
    @State private var editingID: UUID? = nil
    @State private var draft = CleaningTask()
    @State private var toastMsg: String?

    private var pending: [CleaningTask] { store.cleaningTasks.filter { !$0.done }.sorted { $0.dueDate < $1.dueDate } }
    private var completed: [CleaningTask] { store.cleaningTasks.filter { $0.done }.sorted { ($0.completedDate ?? $0.dueDate) > ($1.completedDate ?? $1.dueDate) } }

    var body: some View {
        ScreenScaffold(title: "Clean Plan", subtitle: "Litter, sanitation & cycles",
                       icon: "sparkles", color: Palette.meadow) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Schedule Task", systemImage: "calendar.badge.plus", color: Palette.meadow) { startNew() }
                PrimaryButton(title: "Mark Clean", systemImage: "checkmark.circle.fill",
                              color: Palette.meadowDeep, fill: false) { markNextClean() }
            }

            if !store.overdueCleaning.isEmpty {
                Card {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Palette.danger)
                        Text("\(store.overdueCleaning.count) overdue — these surface on the Dashboard.")
                            .font(.system(size: 13, weight: .medium, design: .rounded)).foregroundColor(Palette.label)
                    }
                }
            }

            SectionHeader(title: "Scheduled", subtitle: "\(pending.count) pending", systemImage: "calendar")
            if pending.isEmpty {
                Card { EmptyState(systemImage: "sparkles", title: "Nothing scheduled",
                                  message: "Plan a cleaning task to keep zones healthy.") }
            } else {
                VStack(spacing: 10) { ForEach(pending) { row($0) } }
            }

            if !completed.isEmpty {
                SectionHeader(title: "Done recently", systemImage: "checkmark.seal.fill")
                VStack(spacing: 10) { ForEach(completed.prefix(6)) { row($0) } }
            }
        }
        .toast($toastMsg)
        .sheet(isPresented: $showForm) { form }
    }

    private func row(_ task: CleaningTask) -> some View {
        HStack(spacing: 12) {
            Button {
                if task.done { undo(task) } else { complete(task) }
            } label: {
                Image(systemName: task.done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24)).foregroundColor(task.done ? Palette.meadow : Palette.tertiary)
            }.buttonStyle(PressableStyle(scale: 0.8))

            VStack(alignment: .leading, spacing: 3) {
                Text(task.title).font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.label).strikethrough(task.done)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Image(systemName: task.kind.symbol).font(.system(size: 11)).foregroundColor(Palette.secondary)
                    Text("\(store.zoneName(task.zoneID)) · \(task.done ? "done" : Fmt.relativeDay(task.dueDate))")
                        .font(.system(size: 12, design: .rounded))
                        .foregroundColor(task.isOverdue ? Palette.danger : Palette.secondary)
                }
            }
            Spacer(minLength: 4)
            if task.recurrenceDays > 0 && !task.done {
                TagChip(text: "every \(task.recurrenceDays)d", color: Palette.sky)
            }
        }
        .cardSurface(13)
        .contextMenu {
            if !task.done {
                Button { startEdit(task) } label: { Label("Edit", systemImage: "pencil") }
            }
            Button {
                store.cleaningTasks.removeAll { $0.id == task.id }
                toastMsg = store.confirmSave("Task removed")
            } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func complete(_ task: CleaningTask) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { store.markCleaningDone(task) }
        if let msg = store.confirmSave("Marked clean") { settings.success(); toastMsg = msg }
    }
    private func undo(_ task: CleaningTask) {
        guard let idx = store.cleaningTasks.firstIndex(where: { $0.id == task.id }) else { return }
        store.cleaningTasks[idx].done = false
        store.cleaningTasks[idx].completedDate = nil
    }
    private func markNextClean() {
        guard let next = pending.first else { toastMsg = "Nothing pending"; settings.tap(); return }
        complete(next)
    }
    private func startNew() {
        editingID = nil
        draft = CleaningTask(title: "", kind: .litter, zoneID: store.sortedZones.first?.id, dueDate: Date(), recurrenceDays: 7)
        showForm = true
    }
    private func startEdit(_ task: CleaningTask) { editingID = task.id; draft = task; showForm = true }
    private func save() {
        if draft.title.isEmpty { draft.title = draft.kind.label }
        let index = editingID.flatMap { id in store.cleaningTasks.firstIndex { $0.id == id } }
        let saved = store.commit(index == nil ? "Task scheduled" : "Task updated") {
            if let i = index { store.cleaningTasks[i] = draft } else { store.cleaningTasks.append(draft) }
        }
        guard let msg = settings.confirm(saved) else { return }
        toastMsg = msg
        showForm = false
    }

    private var form: some View {
        FormSheet(title: editingID == nil ? "Schedule Cleaning" : "Edit Task",
                  onCancel: { showForm = false }, onSave: save) {
            NGField(title: "Title", placeholder: "e.g. Replace coop litter", text: $draft.title, systemImage: "sparkles")
            MenuField(title: "Type", systemImage: "square.stack.3d.up.fill",
                      options: CleanKind.allCases, label: { $0.label }, selection: $draft.kind)
            ZonePickerField(zones: store.sortedZones, selection: $draft.zoneID)
            VStack(alignment: .leading, spacing: 6) {
                Text("Due date").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                DatePicker("", selection: $draft.dueDate, displayedComponents: .date)
                    .labelsHidden().datePickerStyle(GraphicalDatePickerStyle())
                    .accentColor(Palette.meadow)
            }
            Stepper("Repeat every \(draft.recurrenceDays) day\(draft.recurrenceDays == 1 ? "" : "s")",
                    value: $draft.recurrenceDays, in: 0...60)
                .font(.system(size: 15, weight: .medium, design: .rounded))
            Text(draft.recurrenceDays == 0 ? "One-off task." : "A fresh task is created after each completion.")
                .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.tertiary)
        }
    }
}

// MARK: - Screen 22: Morning / Evening Checks

struct DailyCareChecklistView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var period: CheckPeriod = Calendar.current.component(.hour, from: Date()) >= 14 ? .evening : .morning
    @State private var toastMsg: String?

    private let today = Date()

    var body: some View {
        ScreenScaffold(title: "Morning / Evening Checks", subtitle: "Closed items raise your consistency",
                       icon: "checklist", color: Palette.leaf) {

            VStack(alignment: .leading, spacing: 8) {
                Text("Period").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                SegmentedChips(items: CheckPeriod.allCases, label: { $0.label }, selection: $period, color: Palette.leaf)
            }

            HStack(spacing: 16) {
                ProgressRing(progress: store.dayProgress(today, period), color: Palette.leaf, size: 92,
                             label: period.label)
                VStack(alignment: .leading, spacing: 8) {
                    Text(store.isSkipped(today, period) ? "Skipped today" : "Tap items as you go")
                        .font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(Palette.label)
                    Text("7-day consistency: \(Int(store.consistency * 100))%")
                        .font(.system(size: 13, design: .rounded)).foregroundColor(Palette.secondary)
                    HStack(spacing: 10) {
                        ChipButton(title: "Mark Done", systemImage: "checkmark.circle.fill", color: Palette.meadow) { markAll() }
                        ChipButton(title: "Skip Today", systemImage: "moon.zzz.fill", color: Palette.slate) { skip() }
                    }
                }
                Spacer(minLength: 0)
            }
            .cardSurface(16)

            SectionHeader(title: "\(period.label) checks", systemImage: period.symbol)
            VStack(spacing: 10) {
                ForEach(ChecklistItemDef.all) { item in
                    Button { toggle(item) } label: { itemRow(item) }
                        .buttonStyle(PressableStyle())
                }
            }
        }
        .toast($toastMsg)
    }

    private func itemRow(_ item: ChecklistItemDef) -> some View {
        let on = store.isChecked(today, period, item)
        return HStack(spacing: 12) {
            IconBadge(systemImage: item.symbol, color: on ? Palette.meadow : Palette.slate)
            Text(item.title).font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(Palette.label).strikethrough(on)
            Spacer()
            Image(systemName: on ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 24)).foregroundColor(on ? Palette.meadow : Palette.tertiary)
        }
        .cardSurface(14)
    }

    private func toggle(_ item: ChecklistItemDef) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { store.toggleCheck(today, period, item) }
        settings.tap()
    }
    private func markAll() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            for item in ChecklistItemDef.all where !store.isChecked(today, period, item) {
                store.toggleCheck(today, period, item)
            }
        }
        if let msg = store.confirmSave("\(period.label) complete") { settings.success(); toastMsg = msg }
    }
    private func skip() {
        withAnimation { store.skipDay(today, period) }
        settings.tap(); toastMsg = store.confirmSave("Skipped \(period.label.lowercased())")
    }
}
