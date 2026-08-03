//
//  DataStore.swift
//  NestGuard
//
//  The single source of truth for every record in the app. All data lives in
//  @Published arrays, is auto-saved to a JSON file in the app's Documents
//  directory (fully offline, no account), and re-loaded on launch. Derived
//  analytics and risk detection are computed here so views stay thin.
//
//  Two failure modes are kept strictly apart:
//    • no store file yet  → a genuine first launch; the app starts empty and
//      sample data is only ever loaded on explicit request.
//    • file present but unreadable → nothing is written until the user decides
//      what to do, so a damaged file is never silently overwritten.
//  Every write, and every file deletion, reports what actually happened
//  (`storageIssue`), so no screen can confirm a record that was not persisted
//  or an erase that left files behind.
//

import SwiftUI
import Combine

final class DataStore: ObservableObject {

    // MARK: Startup / persistence health

    /// How the store came up on launch.
    enum Status: Equatable {
        /// Loaded from disk, or started clean because there was no file yet.
        case ready
        /// A store file exists but could not be read — writes stay suspended
        /// until the user retries or chooses to start fresh.
        case unreadable(reason: String)
    }

    /// Something storage would not do. One surface for both a record that never
    /// reached disk and files that could not be removed — neither may be
    /// reported as success.
    struct StorageIssue: Equatable {
        enum Kind: Equatable { case write, cleanup }
        var kind: Kind
        var detail: String

        var title: String {
            switch kind {
            case .write:   return "Not saved to this device"
            case .cleanup: return "Files could not be deleted"
            }
        }
    }

    /// Outcome of an operation that changes records and image files together.
    enum StorageResult: Equatable {
        /// Records written and every orphaned file removed.
        case ok
        /// Nothing changed — the write failed and memory was rolled back.
        case notSaved
        /// Records written, but this many image files are still on the device.
        case filesLeftBehind(Int)
    }

    @Published private(set) var status: Status = .ready
    /// True only when no store file existed at launch (a real first run).
    @Published private(set) var isFirstLaunch = false
    /// Non-nil while storage last refused something. Surfaced app-wide.
    @Published private(set) var storageIssue: StorageIssue?
    /// True once the user has hidden the banner for the issue at hand. A new
    /// problem, or any save they trigger themselves, brings it straight back —
    /// dismissing must never silence a record that did not reach storage.
    @Published private(set) var storageIssueAcknowledged = false

    /// Set while `status` is `.unreadable` so an unread file is never clobbered.
    private var writesSuspended = false
    /// Image files that failed to delete and are still on the device.
    private var unremovedPhotoFiles: [String] = []

    // MARK: Collections
    @Published var zones: [Zone] = []
    @Published var groups: [BirdGroup] = []
    @Published var careLogs: [CareLog] = []
    @Published var waterLogs: [WaterLog] = []
    @Published var observations: [HealthObservation] = []
    @Published var cleaningTasks: [CleaningTask] = []
    @Published var routes: [CareRoute] = []
    @Published var transportPlans: [TransportPlan] = []
    @Published var inventory: [InventoryItem] = []
    @Published var costs: [CostEntry] = []
    @Published var tasks: [FarmTask] = []
    @Published var reminders: [Reminder] = []
    @Published var notes: [FarmNote] = []
    @Published var photoNotes: [PhotoNote] = []
    @Published var feedPortions: [FeedPortion] = []
    @Published var capacityResults: [CapacityResult] = []

    // Lightweight state maps
    @Published var checklistState: [String: Bool] = [:]   // "yyyy-MM-dd|period|item" -> done
    @Published var skippedDays: Set<String> = []          // "yyyy-MM-dd|period"
    @Published var resolvedRisks: Set<String> = []        // risk key -> dismissed
    @Published var completedDays: Set<String> = []        // "yyyy-MM-dd" reviews finished

    private var bag = Set<AnyCancellable>()
    private let fileName = "nestguard_store.json"

    // MARK: - Init

    init() {
        switch Self.readSnapshot(at: fileURL) {
        case .loaded(let snap):
            apply(snap)
        case .noFile:
            // Genuine first launch: stay empty. Sample data is opt-in only.
            isFirstLaunch = true
        case .unreadable(let reason):
            status = .unreadable(reason: reason)
            writesSuspended = true
        }
        // Debounced autosave: any published change persists half a second later,
        // by which point the values have already been mutated.
        objectWillChange
            .debounce(for: .seconds(0.4), scheduler: RunLoop.main)
            .sink { [weak self] in _ = self?.save() }
            .store(in: &bag)
    }

    // MARK: - Persistence

    private var fileURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent(fileName)
    }

    struct Snapshot: Codable {
        var zones: [Zone]
        var groups: [BirdGroup]
        var careLogs: [CareLog]
        var waterLogs: [WaterLog]
        var observations: [HealthObservation]
        var cleaningTasks: [CleaningTask]
        var routes: [CareRoute]
        var transportPlans: [TransportPlan]
        var inventory: [InventoryItem]
        var costs: [CostEntry]
        var tasks: [FarmTask]
        var reminders: [Reminder]
        var notes: [FarmNote]
        var photoNotes: [PhotoNote]
        var feedPortions: [FeedPortion]
        var capacityResults: [CapacityResult]
        var checklistState: [String: Bool]
        var skippedDays: [String]
        var resolvedRisks: [String]
        var completedDays: [String]
    }

    /// The current state, packaged for writing — and used as a rollback point by
    /// the transactional operations below.
    private var currentSnapshot: Snapshot {
        Snapshot(
            zones: zones, groups: groups, careLogs: careLogs, waterLogs: waterLogs,
            observations: observations, cleaningTasks: cleaningTasks, routes: routes,
            transportPlans: transportPlans, inventory: inventory, costs: costs,
            tasks: tasks, reminders: reminders, notes: notes, photoNotes: photoNotes,
            feedPortions: feedPortions, capacityResults: capacityResults,
            checklistState: checklistState, skippedDays: Array(skippedDays),
            resolvedRisks: Array(resolvedRisks), completedDays: Array(completedDays))
    }

    /// Writes the current state to disk and reports whether it landed there.
    /// A failure is remembered in `storageIssue` until a later write succeeds.
    @discardableResult
    func save() -> Bool {
        guard !writesSuspended else {
            setWriteError("Saving is paused until the unreadable data file is dealt with.")
            return false
        }
        let snap = currentSnapshot
        do {
            let data = try JSONEncoder().encode(snap)
            try data.write(to: fileURL, options: .atomic)
            setWriteError(nil)
            return true
        } catch {
            setWriteError(error.localizedDescription)
            return false
        }
    }

    /// Saves immediately and hands back `message` only when the write actually
    /// reached disk. Screens use it instead of assuming success, so a failed
    /// save shows no confirmation — the app-wide banner explains what happened.
    func confirmSave(_ message: String) -> String? {
        saveForUser() ? message : nil
    }

    /// Applies a record change as one transaction: mutate, write, and put the
    /// store back exactly as it was if the write fails. A nil result means the
    /// change never happened — forms use it to stay open with the user's input
    /// intact instead of closing over a save that did not land.
    func commit(_ message: String, _ mutate: () -> Void) -> String? {
        let rollback = currentSnapshot
        mutate()
        guard saveForUser() else {
            apply(rollback)
            return nil
        }
        return message
    }

    /// A write the user asked for. Identical to `save()`, except that a failure
    /// always re-raises the banner — dismissing an earlier, identically worded
    /// failure must not swallow the report for this one.
    @discardableResult
    private func saveForUser() -> Bool {
        if save() { return true }
        if storageIssueAcknowledged { storageIssueAcknowledged = false }
        return false
    }

    /// Hides the banner until the next problem the user causes.
    func dismissStorageIssue() {
        if !storageIssueAcknowledged { storageIssueAcknowledged = true }
    }

    /// Retries whatever storage refused last time — the write, or the deletion
    /// of the files that would not go.
    @discardableResult
    func retryStorageOperation() -> Bool {
        if storageIssue?.kind == .cleanup {
            let stillThere = removePhotoFiles(unremovedPhotoFiles)
            setCleanupIssue(stillThere)
            return stillThere.isEmpty
        }
        return save()
    }

    /// Only publishes on a real change — assigning the same value on every
    /// autosave would retrigger `objectWillChange` and loop forever.
    private func setWriteError(_ message: String?) {
        if let message = message {
            let issue = StorageIssue(kind: .write, detail: message)
            guard storageIssue != issue else { return }
            storageIssue = issue
            storageIssueAcknowledged = false
        } else {
            // A good write clears write failures only. Files still stuck on the
            // device stay reported until they are actually gone.
            guard storageIssue?.kind == .write else { return }
            storageIssue = unremovedPhotoFiles.isEmpty
                ? nil
                : StorageIssue(kind: .cleanup, detail: Self.cleanupDetail(unremovedPhotoFiles.count))
            storageIssueAcknowledged = false
        }
    }

    private func setCleanupIssue(_ failedFiles: [String]) {
        unremovedPhotoFiles = failedFiles
        if failedFiles.isEmpty {
            guard storageIssue?.kind == .cleanup else { return }
            storageIssue = nil
            storageIssueAcknowledged = false
        } else {
            let issue = StorageIssue(kind: .cleanup, detail: Self.cleanupDetail(failedFiles.count))
            guard storageIssue != issue else { return }
            storageIssue = issue
            storageIssueAcknowledged = false
        }
    }

    private static func cleanupDetail(_ count: Int) -> String {
        "\(count) photo file\(count == 1 ? " is" : "s are") still on this device — deleting \(count == 1 ? "it" : "them") failed."
    }

    private enum ReadResult {
        case loaded(Snapshot)
        case noFile
        case unreadable(String)
    }

    /// Reads the store file, keeping "nothing saved yet" apart from "saved but
    /// broken" — the two need very different handling.
    private static func readSnapshot(at url: URL) -> ReadResult {
        guard FileManager.default.fileExists(atPath: url.path) else { return .noFile }
        do {
            let data = try Data(contentsOf: url)
            return .loaded(try JSONDecoder().decode(Snapshot.self, from: data))
        } catch {
            return .unreadable(error.localizedDescription)
        }
    }

    private func apply(_ snap: Snapshot) {
        zones = snap.zones; groups = snap.groups; careLogs = snap.careLogs
        waterLogs = snap.waterLogs; observations = snap.observations
        cleaningTasks = snap.cleaningTasks; routes = snap.routes
        transportPlans = snap.transportPlans; inventory = snap.inventory
        costs = snap.costs; tasks = snap.tasks; reminders = snap.reminders
        notes = snap.notes; photoNotes = snap.photoNotes
        feedPortions = snap.feedPortions; capacityResults = snap.capacityResults
        checklistState = snap.checklistState
        skippedDays = Set(snap.skippedDays)
        resolvedRisks = Set(snap.resolvedRisks)
        completedDays = Set(snap.completedDays)
    }

    // MARK: - Recovery from an unreadable file

    /// Re-reads the store file — for when the user fixed whatever blocked it.
    /// Returns true once the app is usable again.
    @discardableResult
    func retryLoad() -> Bool {
        switch Self.readSnapshot(at: fileURL) {
        case .loaded(let snap):
            apply(snap)
            resumeWrites()
            return true
        case .noFile:
            // Photo files stay: they may belong to records in a file the user is
            // still recovering, and nothing here has been confirmed on disk.
            clearCollections()
            isFirstLaunch = true
            resumeWrites()
            return true
        case .unreadable(let reason):
            status = .unreadable(reason: reason)
            writesSuspended = true
            return false
        }
    }

    /// Name the damaged file will be kept under. Worked out before the move so
    /// the user can be told exactly what to look for while they still can.
    static func suggestedBackupName() -> String {
        "nestguard_store_damaged_\(backupStampFormatter.string(from: Date())).json"
    }

    /// Moves the damaged file aside (never deletes it — it may still be
    /// salvageable by hand) and continues with an empty farm.
    /// Returns false, with the reason in `storageIssue`, if it could not be moved.
    @discardableResult
    func startFreshKeepingDamagedFile(named backupName: String) -> Bool {
        let backupURL = fileURL.deletingLastPathComponent().appendingPathComponent(backupName)
        do {
            if FileManager.default.fileExists(atPath: fileURL.path) {
                try FileManager.default.moveItem(at: fileURL, to: backupURL)
            }
        } catch {
            setWriteError("Could not set the damaged file aside: \(error.localizedDescription)")
            return false
        }
        // Images are deliberately kept — they belong to the records inside the
        // file that was just set aside, and are needed to recover it by hand.
        clearCollections()
        isFirstLaunch = true
        resumeWrites()
        return save()
    }

    private func resumeWrites() {
        writesSuspended = false
        status = .ready
        setWriteError(nil)
    }

    private static let backupStampFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd-HHmmss"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    // MARK: - Lookups

    func zone(_ id: UUID?) -> Zone? { zones.first { $0.id == id } }
    func group(_ id: UUID?) -> BirdGroup? { groups.first { $0.id == id } }
    func zoneName(_ id: UUID?) -> String { zone(id)?.name ?? "—" }
    func groupName(_ id: UUID?) -> String { group(id)?.name ?? "—" }
    var sortedZones: [Zone] { zones.sorted { $0.order < $1.order } }
    var totalBirds: Int { groups.reduce(0) { $0 + $1.count } }

    /// Nothing recorded yet — drives the first-run prompt on the dashboard.
    var isEmpty: Bool {
        zones.isEmpty && groups.isEmpty && careLogs.isEmpty && waterLogs.isEmpty
            && observations.isEmpty && cleaningTasks.isEmpty && routes.isEmpty
            && transportPlans.isEmpty && inventory.isEmpty && costs.isEmpty
            && tasks.isEmpty && reminders.isEmpty && notes.isEmpty
            && photoNotes.isEmpty && feedPortions.isEmpty && capacityResults.isEmpty
            && checklistState.isEmpty && skippedDays.isEmpty && completedDays.isEmpty
    }

    // MARK: - Date helpers

    static let dayKeyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()
    func dayKey(_ date: Date) -> String { Self.dayKeyFormatter.string(from: date) }

    // MARK: - Quick Add / care journal

    func addCareLog(_ log: CareLog) {
        careLogs.insert(log, at: 0)
        // Feeding entries with a quantity gently draw down feed stock.
        if log.kind == .feeding, let q = log.quantity, q > 0,
           let idx = inventory.firstIndex(where: { $0.category == .feed }) {
            inventory[idx].quantity = max(0, inventory[idx].quantity - q)
        }
    }

    // MARK: - Cleaning logic

    func markCleaningDone(_ task: CleaningTask) {
        guard let idx = cleaningTasks.firstIndex(where: { $0.id == task.id }) else { return }
        cleaningTasks[idx].done = true
        cleaningTasks[idx].completedDate = Date()
        // Log it into the care journal so analytics pick it up.
        addCareLog(CareLog(kind: .cleaning, zoneID: task.zoneID,
                           detail: cleaningTasks[idx].title))
        // Re-schedule a recurring task.
        if task.recurrenceDays > 0 {
            var next = task
            next.id = UUID()
            next.done = false
            next.completedDate = nil
            next.dueDate = Calendar.current.date(byAdding: .day,
                                                 value: task.recurrenceDays,
                                                 to: Date()) ?? Date()
            cleaningTasks.append(next)
        }
    }

    // MARK: - Feed planner

    /// Applies all feed portions against feed inventory and returns kg deducted.
    func applyFeedPlan() -> Double {
        let totalKg = feedPortions.reduce(0) { $0 + $1.dailyKg }
        guard totalKg > 0 else { return 0 }
        if let idx = inventory.firstIndex(where: { $0.category == .feed }) {
            inventory[idx].quantity = max(0, inventory[idx].quantity - totalKg)
        }
        addCareLog(CareLog(kind: .feeding, detail: "Feed plan applied", quantity: totalKg))
        return totalKg
    }

    var dailyFeedKg: Double { feedPortions.reduce(0) { $0 + $1.dailyKg } }

    /// Days of feed remaining given current stock and the daily plan.
    var feedDaysRemaining: Int? {
        guard dailyFeedKg > 0 else { return nil }
        let stock = inventory.filter { $0.category == .feed }
            .reduce(0.0) { $0 + ($1.unit == .g ? $1.quantity / 1000 : $1.quantity) }
        return Int(stock / dailyFeedKg)
    }

    // MARK: - Checklist

    func checkKey(_ date: Date, _ period: CheckPeriod, _ item: String) -> String {
        "\(dayKey(date))|\(period.rawValue)|\(item)"
    }
    func isChecked(_ date: Date, _ period: CheckPeriod, _ item: ChecklistItemDef) -> Bool {
        checklistState[checkKey(date, period, item.id)] ?? false
    }
    func toggleCheck(_ date: Date, _ period: CheckPeriod, _ item: ChecklistItemDef) {
        let key = checkKey(date, period, item.id)
        checklistState[key] = !(checklistState[key] ?? false)
        skippedDays.remove("\(dayKey(date))|\(period.rawValue)")
    }
    func skipDay(_ date: Date, _ period: CheckPeriod) {
        skippedDays.insert("\(dayKey(date))|\(period.rawValue)")
        for item in ChecklistItemDef.all {
            checklistState[checkKey(date, period, item.id)] = false
        }
    }
    func isSkipped(_ date: Date, _ period: CheckPeriod) -> Bool {
        skippedDays.contains("\(dayKey(date))|\(period.rawValue)")
    }
    func dayProgress(_ date: Date, _ period: CheckPeriod) -> Double {
        let done = ChecklistItemDef.all.filter { isChecked(date, period, $0) }.count
        return Double(done) / Double(ChecklistItemDef.all.count)
    }

    /// Care consistency over the last 7 days (both periods combined).
    var consistency: Double {
        let cal = Calendar.current
        var total = 0, done = 0
        for offset in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: -offset, to: Date()) else { continue }
            for period in CheckPeriod.allCases {
                if isSkipped(day, period) { continue }
                for item in ChecklistItemDef.all {
                    total += 1
                    if isChecked(day, period, item) { done += 1 }
                }
            }
        }
        return total == 0 ? 0 : Double(done) / Double(total)
    }

    // MARK: - Analytics

    func careLogsCount(daysBack: Int) -> [Int] {
        let cal = Calendar.current
        return (0..<daysBack).reversed().map { offset in
            guard let day = cal.date(byAdding: .day, value: -offset, to: Date()) else { return 0 }
            return careLogs.filter { cal.isDate($0.date, inSameDayAs: day) }.count
        }
    }

    func costsThisMonth() -> Double {
        let cal = Calendar.current
        return costs.filter { cal.isDate($0.date, equalTo: Date(), toGranularity: .month) }
            .reduce(0) { $0 + $1.amount }
    }
    func costsByCategory(inMonth: Bool = true) -> [(CostCategory, Double)] {
        let cal = Calendar.current
        let pool = inMonth
            ? costs.filter { cal.isDate($0.date, equalTo: Date(), toGranularity: .month) }
            : costs
        return CostCategory.allCases.map { cat in
            (cat, pool.filter { $0.category == cat }.reduce(0) { $0 + $1.amount })
        }.filter { $0.1 > 0 }
    }
    /// Cost totals for the last N weeks (oldest first).
    func costsByWeek(weeks: Int) -> [Double] {
        let cal = Calendar.current
        return (0..<weeks).reversed().map { offset in
            guard let weekStart = cal.date(byAdding: .weekOfYear, value: -offset,
                                           to: cal.startOfDay(for: Date())) else { return 0 }
            return costs.filter {
                cal.isDate($0.date, equalTo: weekStart, toGranularity: .weekOfYear)
            }.reduce(0) { $0 + $1.amount }
        }
    }

    var lowStockItems: [InventoryItem] { inventory.filter { $0.isLow } }
    var overdueCleaning: [CleaningTask] { cleaningTasks.filter { $0.isOverdue } }
    var openTasks: [FarmTask] { tasks.filter { !$0.done } }
    var openHighPriority: [FarmTask] { tasks.filter { !$0.done && $0.priority == .high } }
    var flaggedObservations: [HealthObservation] { observations.filter { $0.flagged } }

    // MARK: - Risk detection

    var activeRisks: [RiskFlag] {
        var out: [RiskFlag] = []

        for task in overdueCleaning {
            let days = Calendar.current.dateComponents([.day], from: task.dueDate, to: Date()).day ?? 0
            out.append(RiskFlag(
                key: "clean.\(task.id.uuidString)",
                title: "Overdue cleaning",
                detail: "\(task.title) · \(zoneName(task.zoneID)) · \(days)d late",
                severity: days >= 3 ? .critical : .warning,
                route: .cleaning))
        }
        for item in lowStockItems {
            out.append(RiskFlag(
                key: "stock.\(item.id.uuidString)",
                title: "Low stock: \(item.name)",
                detail: "\(numString(item.quantity)) \(item.unit.label) left (min \(numString(item.minLevel)))",
                severity: item.quantity <= 0 ? .critical : .warning,
                route: .inventory))
        }
        for obs in flaggedObservations {
            out.append(RiskFlag(
                key: "obs.\(obs.id.uuidString)",
                title: "Flagged observation",
                detail: "\(groupName(obs.groupID)) · \(obs.symptom.isEmpty ? "needs recheck" : obs.symptom)",
                severity: .critical,
                route: .health))
        }
        for water in waterLogs.filter({ $0.isAlert }) {
            out.append(RiskFlag(
                key: "water.\(water.id.uuidString)",
                title: "Water / heat alert",
                detail: "\(zoneName(water.zoneID)) · \(water.note.isEmpty ? "check conditions" : water.note)",
                severity: .warning,
                route: .water))
        }
        // Overcrowding from the latest capacity result per zone.
        for result in capacityResults where result.isOvercrowded {
            out.append(RiskFlag(
                key: "cap.\(result.zoneID?.uuidString ?? result.id.uuidString)",
                title: "Zone overcrowded",
                detail: "\(zoneName(result.zoneID)) · \(result.verdict)",
                severity: .warning,
                route: .capacity))
        }
        return out
            .filter { !resolvedRisks.contains($0.key) }
            .sorted { $0.severity.rawValue > $1.severity.rawValue }
    }

    func resolveRisk(_ flag: RiskFlag) { resolvedRisks.insert(flag.key) }

    private func numString(_ v: Double) -> String {
        v.rounded() == v ? String(Int(v)) : String(format: "%.1f", v)
    }

    // MARK: - Photo storage

    /// Where photos live. Reading never needs the folder to exist.
    var photosDir: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("photos", isDirectory: true)
    }

    enum PhotoError: LocalizedError {
        case couldNotEncode
        case couldNotWrite(String)
        case recordNotSaved(String)

        var errorDescription: String? {
            switch self {
            case .couldNotEncode:
                return "The photo could not be prepared for saving."
            case .couldNotWrite(let reason):
                return "The photo could not be written to this device: \(reason)"
            case .recordNotSaved(let reason):
                return "The photo was removed again because its note could not be saved: \(reason)"
            }
        }
    }

    /// Writes a JPEG into the photos folder and returns its file name.
    /// Throws instead of reporting a name for a file that is not on disk.
    func saveImage(_ image: UIImage) throws -> String {
        guard let data = image.jpegData(compressionQuality: 0.8) else {
            throw PhotoError.couldNotEncode
        }
        let name = "photo_\(UUID().uuidString).jpg"
        do {
            let dir = photosDir
            if !FileManager.default.fileExists(atPath: dir.path) {
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            }
            try data.write(to: dir.appendingPathComponent(name), options: .atomic)
        } catch {
            throw PhotoError.couldNotWrite(error.localizedDescription)
        }
        return name
    }
    func loadImage(_ name: String) -> UIImage? {
        UIImage(contentsOfFile: photosDir.appendingPathComponent(name).path)
    }

    /// Attaches an image and its note as one unit. The file is written first;
    /// if the note cannot be saved, both the note and the freshly written file
    /// are removed again, so a failed attach leaves nothing orphaned behind.
    func attachPhoto(_ image: UIImage, zoneID: UUID?) throws -> PhotoNote {
        let name = try saveImage(image)
        let note = PhotoNote(date: Date(), caption: "", fileName: name, zoneID: zoneID)
        let previousNotes = photoNotes
        photoNotes.insert(note, at: 0)
        guard saveForUser() else {
            photoNotes = previousNotes
            let reason = storageIssue?.detail ?? "the data file could not be written"
            // Roll the file back too — but only report a leftover if it resists.
            let stuck = removePhotoFiles([name])
            if !stuck.isEmpty { setCleanupIssue(Array(Set(unremovedPhotoFiles + stuck))) }
            throw PhotoError.recordNotSaved(reason)
        }
        return note
    }
    /// Drops a photo note, then its file — in that order. If the record removal
    /// cannot be written, the note is restored and the image is left untouched,
    /// so a failed save never costs the user a photo. A file that refuses to go
    /// is reported rather than passed off as a clean delete.
    @discardableResult
    func deletePhoto(_ note: PhotoNote) -> StorageResult {
        let previousNotes = photoNotes
        photoNotes.removeAll { $0.id == note.id }
        guard saveForUser() else {
            photoNotes = previousNotes
            return .notSaved
        }
        let leftovers = deleteUnreferencedPhotoFiles(from: previousNotes)
        return leftovers.isEmpty ? .ok : .filesLeftBehind(leftovers.count)
    }

    // MARK: - Sample data & reset

    /// Replaces everything with the demo farm. Only ever called from an
    /// explicit button — never on launch.
    @discardableResult
    func loadSampleData() -> StorageResult {
        replaceEverything { clearCollections(); seedSampleData() }
    }

    /// Wipes every record and leaves the app empty.
    @discardableResult
    func eraseAllData() -> StorageResult {
        replaceEverything { clearCollections() }
    }

    /// Applies a wholesale change as one transaction: mutate in memory, write,
    /// and only once the write is confirmed delete the photo files the new state
    /// no longer references. A failed write rolls memory back to the state that
    /// is still on disk and deletes nothing; files that will not delete are
    /// reported instead of being written off.
    private func replaceEverything(_ mutate: () -> Void) -> StorageResult {
        let rollback = currentSnapshot
        let previousNotes = photoNotes
        let wasFirstLaunch = isFirstLaunch

        mutate()

        guard saveForUser() else {
            apply(rollback)
            isFirstLaunch = wasFirstLaunch
            return .notSaved
        }
        let leftovers = deleteUnreferencedPhotoFiles(from: previousNotes)
        isFirstLaunch = false
        return leftovers.isEmpty ? .ok : .filesLeftBehind(leftovers.count)
    }

    /// Removes image files from `previousNotes` that no surviving note points at,
    /// and returns the ones that are still on disk afterwards. Leftovers are
    /// raised app-wide: "erase everything" that quietly leaves photos behind is
    /// a failure the user has to hear about.
    @discardableResult
    private func deleteUnreferencedPhotoFiles(from previousNotes: [PhotoNote]) -> [String] {
        let stillReferenced = Set(photoNotes.map { $0.fileName })
        let orphans = previousNotes.map { $0.fileName }.filter { !stillReferenced.contains($0) }
        let failed = removePhotoFiles(orphans)
        // Report every file stuck on the device, not just this batch's.
        setCleanupIssue(Array(Set(unremovedPhotoFiles + failed)))
        return failed
    }

    /// Deletes the named files, returning those that survived the attempt.
    /// A file that was already gone counts as removed, not as a failure.
    private func removePhotoFiles(_ names: [String]) -> [String] {
        var failed: [String] = []
        for name in Set(names) {
            let url = photosDir.appendingPathComponent(name)
            do {
                try FileManager.default.removeItem(at: url)
            } catch {
                if FileManager.default.fileExists(atPath: url.path) { failed.append(name) }
            }
        }
        return failed
    }

    /// Empties every collection. Never touches files — callers decide when (and
    /// whether) images may go, once their write has been confirmed.
    private func clearCollections() {
        zones = []; groups = []; careLogs = []; waterLogs = []; observations = []
        cleaningTasks = []; routes = []; transportPlans = []; inventory = []
        costs = []; tasks = []; reminders = []; notes = []; photoNotes = []
        feedPortions = []; capacityResults = []
        checklistState = [:]; skippedDays = []; resolvedRisks = []; completedDays = []
    }
}
