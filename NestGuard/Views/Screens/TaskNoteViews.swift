//
//  TaskNoteViews.swift
//  NestGuard — Screens 9, 10, 11, 12
//
//  Farm Tasks, Local Reminders, Structured Notes, Photo Markup.
//

import SwiftUI

// MARK: - Screen 9: Farm Tasks

struct TaskBoardView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showForm = false
    @State private var editingID: UUID? = nil
    @State private var draft = FarmTask()
    @State private var filter: TaskPriority? = nil
    @State private var showFilterSheet = false
    @State private var toastMsg: String?

    private var open: [FarmTask] {
        store.tasks.filter { !$0.done && (filter == nil || $0.priority == filter) }
            .sorted { ($0.priority.rawValue, dueValue($0)) > ($1.priority.rawValue, dueValue($1)) }
    }
    private var doneTasks: [FarmTask] { store.tasks.filter { $0.done } }
    private func dueValue(_ t: FarmTask) -> Double { -(t.dueDate?.timeIntervalSince1970 ?? .greatestFiniteMagnitude) }

    var body: some View {
        ScreenScaffold(title: "Farm Tasks", subtitle: "Priorities, due dates & zones",
                       icon: "checkmark.square.fill", color: Palette.sky) {
            HStack(spacing: 12) {
                PrimaryButton(title: "New Task", systemImage: "plus", color: Palette.sky) { startNew() }
                PrimaryButton(title: "Set Priority", systemImage: "line.3.horizontal.decrease.circle",
                              color: Palette.meadowDeep, fill: false) { showFilterSheet = true }
            }

            if let f = filter {
                HStack(spacing: 8) {
                    TagChip(text: "Filter: \(f.label)", color: f.color, filled: true)
                    Button { withAnimation { filter = nil } } label: {
                        Text("Clear").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                    }
                    Spacer()
                }
            }

            SectionHeader(title: "Open", subtitle: "\(open.count) task\(open.count == 1 ? "" : "s")", systemImage: "tray.full.fill")
            if open.isEmpty {
                Card { EmptyState(systemImage: "checkmark.seal.fill", title: "All done",
                                  message: filter == nil ? "No open tasks. Add one above." : "No open \(filter!.label.lowercased())-priority tasks.") }
            } else {
                VStack(spacing: 10) { ForEach(open) { row($0) } }
            }

            if !doneTasks.isEmpty {
                SectionHeader(title: "Completed", systemImage: "checkmark.circle.fill")
                VStack(spacing: 10) { ForEach(doneTasks.prefix(6)) { row($0) } }
            }
        }
        .toast($toastMsg)
        .actionSheet(isPresented: $showFilterSheet) {
            ActionSheet(title: Text("Filter by priority"), buttons: [
                .default(Text("All")) { withAnimation { filter = nil } },
                .default(Text("High")) { withAnimation { filter = .high } },
                .default(Text("Normal")) { withAnimation { filter = .normal } },
                .default(Text("Low")) { withAnimation { filter = .low } },
                .cancel()
            ])
        }
        .sheet(isPresented: $showForm) { form }
    }

    private func row(_ task: FarmTask) -> some View {
        HStack(spacing: 12) {
            Button { toggle(task) } label: {
                Image(systemName: task.done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24)).foregroundColor(task.done ? Palette.meadow : Palette.tertiary)
            }.buttonStyle(PressableStyle(scale: 0.8))
            Capsule().fill(task.priority.color).frame(width: 4, height: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title).font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.label).strikethrough(task.done).lineLimit(1)
                HStack(spacing: 6) {
                    if let due = task.dueDate {
                        Text(Fmt.relativeDay(due)).font(.system(size: 12, design: .rounded))
                            .foregroundColor(!task.done && due < Date() ? Palette.danger : Palette.secondary)
                    }
                    if task.zoneID != nil {
                        Text("· \(store.zoneName(task.zoneID))").font(.system(size: 12, design: .rounded)).foregroundColor(Palette.secondary)
                    }
                }
            }
            Spacer(minLength: 4)
            TagChip(text: task.priority.label, color: task.priority.color)
        }
        .cardSurface(13)
        .contextMenu {
            Menu {
                ForEach(TaskPriority.allCases) { p in
                    Button { setPriority(task, p) } label: { Label(p.label, systemImage: "flag.fill") }
                }
            } label: { Label("Priority", systemImage: "flag") }
            Button { startEdit(task) } label: { Label("Edit", systemImage: "pencil") }
            Button {
                store.tasks.removeAll { $0.id == task.id }
                toastMsg = store.confirmSave("Task deleted")
            } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func toggle(_ task: FarmTask) {
        guard let idx = store.tasks.firstIndex(where: { $0.id == task.id }) else { return }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { store.tasks[idx].done.toggle() }
        settings.tap()
    }
    private func setPriority(_ task: FarmTask, _ p: TaskPriority) {
        guard let idx = store.tasks.firstIndex(where: { $0.id == task.id }) else { return }
        store.tasks[idx].priority = p; settings.tap()
        toastMsg = store.confirmSave("Priority: \(p.label)")
    }
    private func startNew() { editingID = nil; draft = FarmTask(title: "", priority: .normal, dueDate: Date()); showForm = true }
    private func startEdit(_ t: FarmTask) { editingID = t.id; draft = t; showForm = true }
    private func save() {
        guard !draft.title.isEmpty else { return }
        let index = editingID.flatMap { id in store.tasks.firstIndex { $0.id == id } }
        let saved = store.commit(index == nil ? "Task added" : "Task updated") {
            if let i = index { store.tasks[i] = draft } else { store.tasks.append(draft) }
        }
        // Nothing was written: keep the form open with the draft intact.
        guard let msg = settings.confirm(saved) else { return }
        toastMsg = msg
        showForm = false
    }

    private var form: some View {
        FormSheet(title: editingID == nil ? "New Task" : "Edit Task",
                  canSave: !draft.title.isEmpty, onCancel: { showForm = false }, onSave: save) {
            NGField(title: "Title", placeholder: "e.g. Fix run netting", text: $draft.title, systemImage: "checkmark.square.fill")
            VStack(alignment: .leading, spacing: 8) {
                Text("Priority").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                SegmentedChips(items: TaskPriority.allCases, label: { $0.label }, selection: $draft.priority, color: draft.priority.color)
            }
            ZonePickerField(zones: store.sortedZones, selection: $draft.zoneID)
            VStack(alignment: .leading, spacing: 6) {
                Toggle(isOn: Binding(get: { draft.dueDate != nil },
                                     set: { draft.dueDate = $0 ? Date() : nil })) {
                    Text("Has due date").font(.system(size: 15, weight: .semibold, design: .rounded))
                }.toggleStyle(SwitchToggleStyle(tint: Palette.sky))
                if draft.dueDate != nil {
                    DatePicker("", selection: Binding(get: { draft.dueDate ?? Date() }, set: { draft.dueDate = $0 }),
                               displayedComponents: .date).labelsHidden().accentColor(Palette.sky)
                }
            }
            NGField(title: "Note", placeholder: "Details", text: $draft.note, systemImage: "text.alignleft")
        }
    }
}

// MARK: - Screen 10: Local Reminders

struct ReminderQueueView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @ObservedObject private var notifications = NotificationManager.shared
    @State private var showForm = false
    @State private var editingID: UUID? = nil
    @State private var draft = Reminder()
    @State private var draftTime = Date()
    @State private var toastMsg: String?

    var body: some View {
        ScreenScaffold(title: "Local Reminders", subtitle: "Gentle on-device prompts — no account",
                       icon: "bell.fill", color: Palette.straw) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Add Reminder", systemImage: "plus", color: Palette.straw) { startNew() }
                PrimaryButton(title: "Snooze", systemImage: "moon.zzz.fill",
                              color: Palette.meadowDeep, fill: false) { snooze() }
            }

            if !notifications.authorized {
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Notifications are off", systemImage: "bell.slash.fill")
                            .font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(Palette.label)
                        Text("Enable local notifications to receive these prompts.")
                            .font(.system(size: 13, design: .rounded)).foregroundColor(Palette.secondary)
                        ChipButton(title: "Enable", systemImage: "bell.fill", color: Palette.straw) {
                            notifications.requestAuthorization { granted in
                                settings.notificationsEnabled = granted
                                guard granted else { toastMsg = "Permission denied"; return }
                                notifications.reschedule(all: store.reminders, enabled: true) { scheduled, requested in
                                    toastMsg = scheduled == requested
                                        ? "Notifications enabled"
                                        : "\(scheduled) of \(requested) reminders scheduled"
                                }
                            }
                        }
                    }
                }
            }

            if store.reminders.isEmpty {
                Card { EmptyState(systemImage: "bell", title: "No reminders", message: "Add a gentle prompt for your routine.") }
            } else {
                VStack(spacing: 10) { ForEach(store.reminders) { row($0) } }
            }
        }
        .toast($toastMsg)
        .onAppear { notifications.refreshStatus() }
        .sheet(isPresented: $showForm) { form }
    }

    private func row(_ reminder: Reminder) -> some View {
        let idx = store.reminders.firstIndex { $0.id == reminder.id }
        return HStack(spacing: 12) {
            IconBadge(systemImage: reminder.kind.symbol, color: Palette.straw)
            VStack(alignment: .leading, spacing: 2) {
                Text(reminder.title.isEmpty ? reminder.kind.label : reminder.title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(Palette.label).lineLimit(1)
                Text("\(reminder.kind.label) · \(reminder.timeString)")
                    .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.secondary)
            }
            Spacer(minLength: 4)
            Toggle("", isOn: Binding(
                get: { reminder.enabled },
                set: { newVal in
                    guard let idx = idx else { return }
                    store.reminders[idx].enabled = newVal
                    handleToggle(store.reminders[idx])
                })).labelsHidden().toggleStyle(SwitchToggleStyle(tint: Palette.straw))
        }
        .cardSurface(13)
        .contextMenu {
            Button { startEdit(reminder) } label: { Label("Edit", systemImage: "pencil") }
            Button {
                notifications.cancel(reminder)
                store.reminders.removeAll { $0.id == reminder.id }
                toastMsg = store.confirmSave("Reminder deleted")
            } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func handleToggle(_ reminder: Reminder) {
        settings.tap()
        guard reminder.enabled else {
            notifications.cancel(reminder)
            toastMsg = store.confirmSave("Reminder off")
            return
        }
        if notifications.authorized {
            scheduleAndReport(reminder)
        } else {
            notifications.requestAuthorization { granted in
                settings.notificationsEnabled = granted
                if granted {
                    scheduleAndReport(reminder)
                } else {
                    turnOffAfterRefusal(reminder)
                    toastMsg = "Enable notifications in Settings"
                }
            }
        }
    }

    /// Confirms the prompt only once iOS has accepted it.
    private func scheduleAndReport(_ reminder: Reminder) {
        notifications.schedule(reminder) { accepted in
            guard accepted else {
                turnOffAfterRefusal(reminder)
                toastMsg = "iOS didn't accept this reminder"
                return
            }
            toastMsg = store.confirmSave("Scheduled for \(reminder.timeString)")
        }
    }

    /// Puts the switch back to off when no prompt was registered, so the saved
    /// record never claims a reminder that does not exist.
    private func turnOffAfterRefusal(_ reminder: Reminder) {
        guard let idx = store.reminders.firstIndex(where: { $0.id == reminder.id }) else { return }
        store.reminders[idx].enabled = false
        _ = store.save()
    }
    private func snooze() {
        guard store.reminders.contains(where: { $0.enabled }) else { toastMsg = "No active reminders"; settings.tap(); return }
        guard notifications.authorized else {
            notifications.requestAuthorization { granted in
                settings.notificationsEnabled = granted
                if granted { scheduleSnooze() }
            }
            return
        }
        scheduleSnooze()
    }
    private func scheduleSnooze() {
        let content = UNMutableNotificationContent()
        content.title = "NestGuard · Snoozed"
        content.body = "Reminder snoozed — time for your round."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 15 * 60, repeats: false)
        let request = UNNotificationRequest(identifier: "nestguard.snooze",
                                            content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request) { error in
            DispatchQueue.main.async {
                guard error == nil else {
                    toastMsg = "iOS didn't accept the snooze"
                    return
                }
                settings.success(); toastMsg = "Snoozed 15 min"
            }
        }
    }

    private func startNew() {
        editingID = nil
        draft = Reminder(title: "", kind: .custom, hour: 8, minute: 0, enabled: true)
        draftTime = timeDate(8, 0)
        showForm = true
    }
    private func startEdit(_ r: Reminder) {
        editingID = r.id; draft = r; draftTime = timeDate(r.hour, r.minute); showForm = true
    }
    private func save() {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: draftTime)
        draft.hour = comps.hour ?? 8; draft.minute = comps.minute ?? 0
        if draft.title.isEmpty { draft.title = draft.kind.label }
        let index = editingID.flatMap { id in store.reminders.firstIndex { $0.id == id } }
        let saved = store.commit("Reminder saved") {
            if let i = index { store.reminders[i] = draft } else { store.reminders.append(draft) }
        }
        // Nothing was written: keep the form open with the draft intact.
        guard let msg = settings.confirm(saved) else { return }
        toastMsg = msg
        showForm = false
        // The record is stored either way; the prompt only counts if iOS took it.
        guard draft.enabled && notifications.authorized else { return }
        let scheduled = draft
        notifications.schedule(scheduled) { accepted in
            guard !accepted else { return }
            turnOffAfterRefusal(scheduled)
            toastMsg = "Saved, but iOS didn't accept the prompt"
        }
    }
    private func timeDate(_ h: Int, _ m: Int) -> Date {
        Calendar.current.date(bySettingHour: h, minute: m, second: 0, of: Date()) ?? Date()
    }

    private var form: some View {
        FormSheet(title: editingID == nil ? "Add Reminder" : "Edit Reminder",
                  onCancel: { showForm = false }, onSave: save) {
            NGField(title: "Title", placeholder: "e.g. Collect eggs", text: $draft.title, systemImage: "bell.fill")
            MenuField(title: "Type", systemImage: "tag.fill", options: ReminderKind.allCases, label: { $0.label }, selection: $draft.kind)
            VStack(alignment: .leading, spacing: 6) {
                Text("Time").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                DatePicker("", selection: $draftTime, displayedComponents: .hourAndMinute)
                    .labelsHidden().datePickerStyle(WheelDatePickerStyle()).accentColor(Palette.straw)
            }
            Toggle(isOn: $draft.enabled) {
                Text("Enabled").font(.system(size: 15, weight: .semibold, design: .rounded))
            }.toggleStyle(SwitchToggleStyle(tint: Palette.straw))
            Text("Opens the \(draft.kind.route.rawValue) screen when tapped.")
                .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.tertiary)
        }
    }
}

// MARK: - Screen 11: Structured Notes

struct NotesBoardView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showForm = false
    @State private var editingID: UUID? = nil
    @State private var draft = FarmNote()
    @State private var zoneFilter: UUID? = nil
    @State private var showZoneMenu = false
    @State private var toastMsg: String?

    private var notes: [FarmNote] {
        store.notes.filter { zoneFilter == nil || $0.zoneID == zoneFilter }.sorted { $0.date > $1.date }
    }

    var body: some View {
        ScreenScaffold(title: "Structured Notes", subtitle: "Context cards with zone, group & tag",
                       icon: "note.text", color: Palette.slate) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Add Note", systemImage: "plus", color: Palette.slate) { startNew() }
                Menu {
                    Button { zoneFilter = nil } label: { Label("All zones", systemImage: zoneFilter == nil ? "checkmark" : "map") }
                    ForEach(store.sortedZones) { z in
                        Button { zoneFilter = z.id } label: { Label(z.name, systemImage: zoneFilter == z.id ? "checkmark" : "mappin") }
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "link").font(.system(size: 16, weight: .bold))
                        Text("Link to Zone").font(.system(size: 16, weight: .semibold, design: .rounded))
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 15)
                    .foregroundColor(Palette.meadowDeep).background(Palette.meadowDeep.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }

            if zoneFilter != nil {
                HStack {
                    TagChip(text: "Zone: \(store.zoneName(zoneFilter))", color: Palette.meadow, filled: true)
                    Button { zoneFilter = nil } label: {
                        Text("Clear").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                    }
                    Spacer()
                }
            }

            if notes.isEmpty {
                Card { EmptyState(systemImage: "note.text", title: "No notes", message: "Capture context you'll want later.") }
            } else {
                VStack(spacing: 10) { ForEach(notes) { card($0) } }
            }
        }
        .toast($toastMsg)
        .sheet(isPresented: $showForm) { form }
    }

    private func card(_ note: FarmNote) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(note.title).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundColor(Palette.label)
                Spacer()
                Text(Fmt.shortDate.string(from: note.date)).font(.system(size: 12, design: .rounded)).foregroundColor(Palette.tertiary)
            }
            if !note.body.isEmpty {
                Text(note.body).font(.system(size: 14, design: .rounded)).foregroundColor(Palette.secondary)
            }
            HStack(spacing: 6) {
                if note.zoneID != nil { TagChip(text: store.zoneName(note.zoneID), color: Palette.meadow) }
                if note.groupID != nil { TagChip(text: store.groupName(note.groupID), color: Palette.straw) }
                if !note.tag.isEmpty { TagChip(text: "#\(note.tag)", color: Palette.berry) }
            }
        }
        .cardSurface(15)
        .contextMenu {
            Button { startEdit(note) } label: { Label("Edit", systemImage: "pencil") }
            Button {
                store.notes.removeAll { $0.id == note.id }
                toastMsg = store.confirmSave("Note deleted")
            } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func startNew() {
        editingID = nil
        draft = FarmNote(date: Date(), title: "", zoneID: zoneFilter ?? store.sortedZones.first?.id)
        showForm = true
    }
    private func startEdit(_ n: FarmNote) { editingID = n.id; draft = n; showForm = true }
    private func save() {
        if draft.title.isEmpty { draft.title = "Note" }
        let index = editingID.flatMap { id in store.notes.firstIndex { $0.id == id } }
        let saved = store.commit(index == nil ? "Note added" : "Note updated") {
            if let i = index { store.notes[i] = draft } else { store.notes.insert(draft, at: 0) }
        }
        guard let msg = settings.confirm(saved) else { return }
        toastMsg = msg
        showForm = false
    }

    private var form: some View {
        FormSheet(title: editingID == nil ? "Add Note" : "Edit Note",
                  onCancel: { showForm = false }, onSave: save) {
            NGField(title: "Title", placeholder: "Short title", text: $draft.title, systemImage: "textformat")
            VStack(alignment: .leading, spacing: 6) {
                Text("Note").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                ZStack(alignment: .topLeading) {
                    if draft.body.isEmpty {
                        Text("What's the context?").font(.system(size: 16, design: .rounded))
                            .foregroundColor(Palette.tertiary).padding(.horizontal, 14).padding(.vertical, 14)
                    }
                    TextEditor(text: $draft.body).frame(height: 110).padding(8)
                        .background(Palette.surfaceAlt).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
            ZonePickerField(zones: store.sortedZones, selection: $draft.zoneID)
            GroupPickerField(groups: store.groups, selection: $draft.groupID)
            NGField(title: "Tag", placeholder: "behaviour, repair…", text: $draft.tag, systemImage: "number")
        }
    }
}

// MARK: - Screen 12: Photo Notes

struct PhotoMarkupView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showSourceSheet = false
    @State private var showPicker = false
    @State private var pickerSource: PhotoPicker.Source = .library
    @State private var editingNoteID: UUID? = nil
    @State private var toastMsg: String?
    @State private var photoError: String?
    @State private var showPhotoError = false

    var body: some View {
        ScreenScaffold(title: "Photo Notes", subtitle: "Attach a photo and mark the problem spot",
                       icon: "photo.fill", color: Palette.berry) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Attach Photo", systemImage: "camera.fill", color: Palette.berry) {
                    showSourceSheet = true
                }
                PrimaryButton(title: "Mark Area", systemImage: "scope",
                              color: Palette.meadowDeep, fill: false) {
                    if let first = store.photoNotes.first { editingNoteID = first.id }
                    else { toastMsg = "Attach a photo first"; settings.tap() }
                }
            }

            if store.photoNotes.isEmpty {
                Card { EmptyState(systemImage: "photo.on.rectangle.angled", title: "No photos",
                                  message: "Attach a coop or yard photo and tag a problem area.") }
            } else {
                VStack(spacing: 12) {
                    ForEach(store.photoNotes.sorted { $0.date > $1.date }) { note in
                        photoCard(note)
                    }
                }
            }
        }
        .toast($toastMsg)
        .actionSheet(isPresented: $showSourceSheet) {
            ActionSheet(title: Text("Attach photo"), buttons: [
                .default(Text("Photo Library")) { pickerSource = .library; showPicker = true },
                .default(Text("Camera")) { pickerSource = .camera; showPicker = true },
                .cancel()
            ])
        }
        .sheet(isPresented: $showPicker) {
            PhotoPicker(source: pickerSource) { image in attach(image) }
        }
        .sheet(item: Binding(get: { editingNoteID.map { IDWrap(id: $0) } },
                             set: { editingNoteID = $0?.id })) { wrap in
            PhotoMarkupEditor(noteID: wrap.id)
        }
        .alert(isPresented: $showPhotoError) {
            Alert(title: Text("Photo not saved"),
                  message: Text(photoError ?? "The photo could not be written to this device."),
                  dismissButton: .default(Text("OK")))
        }
    }

    /// File and record land together or not at all — the store rolls both back
    /// if either half fails, so nothing is confirmed that is not on disk.
    private func attach(_ image: UIImage) {
        do {
            let note = try store.attachPhoto(image, zoneID: store.sortedZones.first?.id)
            editingNoteID = note.id
            toastMsg = "Photo attached"
        } catch {
            report(photoFailure: error.localizedDescription)
        }
    }

    /// The picker sheet is still on screen when this runs — let it go first,
    /// otherwise the alert never appears.
    private func report(photoFailure message: String) {
        photoError = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { showPhotoError = true }
    }

    private func photoCard(_ note: PhotoNote) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topLeading) {
                if let img = store.loadImage(note.fileName) {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(height: 180).frame(maxWidth: .infinity).clipped()
                        .overlay(markerOverlay(note))
                } else {
                    Rectangle().fill(Palette.surfaceAlt).frame(height: 180)
                        .overlay(Image(systemName: "photo").font(.system(size: 40)).foregroundColor(Palette.tertiary))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(note.caption.isEmpty ? "Untitled photo" : note.caption)
                        .font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(Palette.label)
                    Text("\(store.zoneName(note.zoneID)) · \(Fmt.shortDate.string(from: note.date))")
                        .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.secondary)
                }
                Spacer()
                ChipButton(title: "Mark", systemImage: "scope", color: Palette.berry) { editingNoteID = note.id }
            }
        }
        .cardSurface(12)
        .contextMenu {
            Button { editingNoteID = note.id } label: { Label("Edit", systemImage: "pencil") }
            Button {
                // The store keeps the note and the image if the write fails.
                switch store.deletePhoto(note) {
                case .ok:
                    toastMsg = "Photo deleted"
                case .notSaved:
                    toastMsg = nil
                case .filesLeftBehind:
                    toastMsg = "Note removed — the image file would not delete"
                }
            } label: { Label("Delete", systemImage: "trash") }
        }
    }

    @ViewBuilder private func markerOverlay(_ note: PhotoNote) -> some View {
        if note.hasMarker {
            GeometryReader { geo in
                ZStack {
                    Circle().stroke(Palette.danger, lineWidth: 3).frame(width: 34, height: 34)
                    Circle().fill(Palette.danger.opacity(0.3)).frame(width: 34, height: 34)
                }
                .position(x: geo.size.width * CGFloat(note.markerX),
                          y: geo.size.height * CGFloat(note.markerY))
            }
        }
    }
}

/// Small Identifiable wrapper so we can drive a `.sheet(item:)` from a UUID.
struct IDWrap: Identifiable { let id: UUID }

struct PhotoMarkupEditor: View {
    let noteID: UUID
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.presentationMode) private var presentationMode

    private var index: Int? { store.photoNotes.firstIndex { $0.id == noteID } }

    var body: some View {
        NavigationView {
            Group {
                if let idx = index {
                    ScrollView {
                        VStack(spacing: 18) {
                            Text("Tap or drag on the photo to mark a problem area.")
                                .font(.system(size: 13, design: .rounded)).foregroundColor(Palette.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            if let img = store.loadImage(store.photoNotes[idx].fileName) {
                                GeometryReader { geo in
                                    Image(uiImage: img).resizable().scaledToFit()
                                        .frame(width: geo.size.width)
                                        .overlay(
                                            GeometryReader { ig in
                                                ZStack {
                                                    if store.photoNotes[idx].hasMarker {
                                                        markerDot
                                                            .position(x: ig.size.width * CGFloat(store.photoNotes[idx].markerX),
                                                                      y: ig.size.height * CGFloat(store.photoNotes[idx].markerY))
                                                    }
                                                }
                                                .frame(width: ig.size.width, height: ig.size.height)
                                                .contentShape(Rectangle())
                                                .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                                                    let x = min(max(value.location.x / ig.size.width, 0), 1)
                                                    let y = min(max(value.location.y / ig.size.height, 0), 1)
                                                    store.photoNotes[idx].markerX = Double(x)
                                                    store.photoNotes[idx].markerY = Double(y)
                                                    store.photoNotes[idx].hasMarker = true
                                                })
                                            }
                                        )
                                }
                                .frame(height: 320)
                            }

                            NGField(title: "Caption", placeholder: "Describe the issue",
                                    text: Binding(get: { store.photoNotes[idx].caption },
                                                  set: { store.photoNotes[idx].caption = $0 }),
                                    systemImage: "text.alignleft")
                            ZonePickerField(zones: store.sortedZones,
                                            selection: Binding(get: { store.photoNotes[idx].zoneID },
                                                               set: { store.photoNotes[idx].zoneID = $0 }))
                            if store.photoNotes[idx].hasMarker {
                                ChipButton(title: "Clear marker", systemImage: "xmark.circle", color: Palette.slate) {
                                    store.photoNotes[idx].hasMarker = false
                                }
                            }
                        }
                        .padding(20)
                    }
                } else {
                    EmptyState(systemImage: "photo", title: "Photo missing", message: "This photo is no longer available.")
                }
            }
            .background(Palette.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("Mark Area")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { settings.success(); presentationMode.wrappedValue.dismiss() }
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
            }
        }
    }

    private var markerDot: some View {
        ZStack {
            Circle().fill(Palette.danger.opacity(0.3)).frame(width: 40, height: 40)
            Circle().stroke(Palette.danger, lineWidth: 3).frame(width: 40, height: 40)
            Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).foregroundColor(Palette.danger)
        }
    }
}
