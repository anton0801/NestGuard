//
//  NotificationManager.swift
//  NestGuard
//
//  Thin wrapper around UNUserNotificationCenter. Schedules / cancels real
//  local notifications for the reminder queue. No remote/push — fully local.
//

import Foundation
import UserNotifications

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()
    private let center = UNUserNotificationCenter.current()

    @Published var authorized: Bool = false
    /// Why the last scheduling attempt was refused, if it was. iOS rejects
    /// requests for its own reasons (the 64-pending limit, an invalid trigger),
    /// so nothing may assume `add` succeeded.
    @Published private(set) var lastScheduleError: String?

    private init() { refreshStatus() }

    func refreshStatus() {
        center.getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorized = settings.authorizationStatus == .authorized
                    || settings.authorizationStatus == .provisional
            }
        }
    }

    /// Requests permission; returns the granted result on the main queue.
    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.authorized = granted
                completion?(granted)
            }
        }
    }

    /// Schedules a daily repeating notification for one reminder.
    /// The completion reports on the main queue whether the reminder's state was
    /// actually reached — false means iOS refused the request and no prompt
    /// exists, so callers must not tell the user it was created.
    func schedule(_ reminder: Reminder, completion: ((Bool) -> Void)? = nil) {
        guard reminder.enabled else {
            // Nothing to register: cancelling always reaches the wanted state.
            cancel(reminder)
            completion?(true)
            return
        }
        let content = UNMutableNotificationContent()
        content.title = "NestGuard · \(reminder.kind.label)"
        content.body = reminder.title.isEmpty ? "Time for your \(reminder.kind.label.lowercased())." : reminder.title
        content.sound = .default
        content.userInfo = ["route": reminder.kind.route.rawValue]

        var comps = DateComponents()
        comps.hour = reminder.hour
        comps.minute = reminder.minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: reminder.notificationID,
                                            content: content, trigger: trigger)
        center.add(request) { [weak self] error in
            DispatchQueue.main.async {
                self?.lastScheduleError = error?.localizedDescription
                completion?(error == nil)
            }
        }
    }

    func cancel(_ reminder: Reminder) {
        center.removePendingNotificationRequests(withIdentifiers: [reminder.notificationID])
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    /// Re-syncs all reminders (used when toggling the global setting).
    /// The completion reports on the main queue how many of the enabled
    /// reminders iOS accepted, out of how many were requested.
    func reschedule(all reminders: [Reminder], enabled: Bool,
                    completion: ((_ scheduled: Int, _ requested: Int) -> Void)? = nil) {
        cancelAll()
        let wanted = enabled ? reminders.filter { $0.enabled } : []
        guard !wanted.isEmpty else {
            completion?(0, 0)
            return
        }
        var accepted = 0
        let group = DispatchGroup()
        for r in wanted {
            group.enter()
            // Every completion lands on the main queue, so the counter is safe.
            schedule(r) { ok in
                if ok { accepted += 1 }
                group.leave()
            }
        }
        group.notify(queue: .main) { completion?(accepted, wanted.count) }
    }
}
