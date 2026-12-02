import Foundation
import UIKit
import UserNotifications

final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }
}

@MainActor
final class NotificationScheduler {
    static let shared = NotificationScheduler()

    private let center = UNUserNotificationCenter.current()
    static let leadDaysKey = "notifyLeadDays"
    static let hourKey = "notifyHour"

    private var leadTimeDays: Int {
        let value = UserDefaults.standard.object(forKey: Self.leadDaysKey) as? Int ?? 14
        return max(1, value)
    }

    private var notifyHour: Int {
        UserDefaults.standard.object(forKey: Self.hourKey) as? Int ?? 9
    }

    func requestAuthorization() async {
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    private func isAuthorized() async -> Bool {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return true
        default: return false
        }
    }

    func reschedule(for item: TrackedItem) async {
        cancel(for: item)
        guard !item.isArchived, let due = item.dueDate else { return }
        guard await isAuthorized() else { return }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let dueDay = calendar.startOfDay(for: due)

        let isExpiry = item.expiryDate.map { expiry in
            expiry <= (item.intervalDueDate ?? .distantFuture)
        } ?? false

        if let leadDay = calendar.date(byAdding: .day, value: -leadTimeDays, to: dueDay),
           leadDay > today {
            schedule(
                id: "\(item.id.uuidString)-lead",
                title: "\(item.name) due soon",
                body: "Due in \(leadTimeDays) days. Open Replace It to log the swap.",
                on: calendar.date(bySettingHour: notifyHour, minute: 0, second: 0, of: leadDay) ?? leadDay
            )
        }

        if dueDay >= today {
            schedule(
                id: "\(item.id.uuidString)-due",
                title: isExpiry ? "\(item.name) has expired" : "Time to replace \(item.name)",
                body: isExpiry
                    ? "It has reached the end of its safe life. Replace it now."
                    : "It's due today. Replace it and log the date.",
                on: calendar.date(bySettingHour: notifyHour, minute: 0, second: 0, of: dueDay) ?? dueDay
            )
        }
    }

    func cancel(for item: TrackedItem) {
        center.removePendingNotificationRequests(withIdentifiers: [
            "\(item.id.uuidString)-lead",
            "\(item.id.uuidString)-due"
        ])
    }

    func rescheduleAll(_ items: [TrackedItem]) async {
        for item in items {
            await reschedule(for: item)
        }
    }

    private func schedule(id: String, title: String, body: String, on date: Date) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(request)
    }
}
