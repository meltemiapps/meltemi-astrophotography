// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation
import UserNotifications

struct PlannedNotification: Equatable, Sendable {
    var id: String
    var alarmID: UUID
    var date: Date
    var title: String
    var body: String
    var sound: AlarmSound
}

/// Turns alarms into local notifications. The system keeps at most 64 per app, so nightly alarms are planned a week ahead
/// and planned again each time the app opens or something changes.
enum AlarmScheduler {
    static let limit = 60

    static func plan(_ state: SkyState, now: Date = .now) -> [PlannedNotification] {
        let all = state.alarms.flatMap { a in
            a.occurrences(after: now, at: state.site).map { d in
                PlannedNotification(id: "\(a.id.uuidString)@\(Int(d.timeIntervalSince1970))", alarmID: a.id, date: d, title: a.title,
                                    body: a.leadMinutes > 0 ? String(localized: "In \(a.leadMinutes) minutes. \(a.kind.message)") : a.kind.message, sound: a.sound)
            }
        }
        return Array(all.sorted { $0.date < $1.date }.prefix(limit))
    }

    static func request(_ p: PlannedNotification) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = p.title; content.body = p.body
        content.sound = p.sound.fileName.map { UNNotificationSound(named: UNNotificationSoundName($0)) } ?? .default
        content.interruptionLevel = .timeSensitive
        content.threadIdentifier = p.alarmID.uuidString
        // In UTC, so that the alarm rings at the same moment when you travel to another time zone.
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = .gmt
        var parts = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: p.date)
        parts.calendar = calendar; parts.timeZone = .gmt
        return UNNotificationRequest(identifier: p.id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
    }

    static func schedule(_ plan: [PlannedNotification]) async {
        let center = UNUserNotificationCenter.current()
        let wanted = Set(plan.map(\.id))
        let pending = await center.pendingNotificationRequests().map(\.identifier)
        center.removePendingNotificationRequests(withIdentifiers: pending.filter { !wanted.contains($0) })
        guard !Task.isCancelled else { return }
        for p in plan { try? await center.add(request(p)) }
    }

    static func askPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
    static func isDenied() async -> Bool { await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied }
}

/// Shows alarms as a banner with sound while the app is open too.
final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate, Sendable {
    static let shared = NotificationPresenter()
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions { [.banner, .sound, .list] }
}
