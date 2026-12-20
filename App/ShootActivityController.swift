// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import ActivityKit
import Foundation

/// Starts and ends the Lock Screen countdown. It runs on the device only, without push messages.
@MainActor
enum ShootActivityController {
    /// Counts down to the next alarm, or to the next change of darkness. Returns the sentence to show to the person.
    static func start(_ model: AppModel) -> String {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return String(localized: "Live Activities are off. Switch them on for Meltemi Astro in the Settings app.") }
        let now = Date.now, title: String, symbol: String, target: Date
        if let a = model.state.nextAlarm(after: now), a.date.timeIntervalSince(now) < 8 * 3600 { (title, symbol, target) = (a.alarm.title, a.alarm.kind.symbol, a.date) }
        else if let t = model.nextTwilight, t.date.timeIntervalSince(now) < 8 * 3600 { (title, symbol, target) = (t.kind.title, t.kind == .start ? "moon.stars.fill" : "sun.horizon.fill", t.date) }
        else { return String(localized: "Nothing is due in the next 8 hours, which is the longest countdown the system allows. Try again closer to dusk.") }
        let attributes = ShootActivityAttributes(title: title, symbol: symbol, siteName: model.site.displayName,
                                                 coordinates: SkyFormat.coordinates(model.site.latitude, model.site.longitude), start: now)
        let content = ActivityContent(state: ShootActivityAttributes.ContentState(target: target, moonPercent: AstroEngine.moonPhase(now).percent), staleDate: target)
        endAll()
        do {
            _ = try Activity.request(attributes: attributes, content: content)
            return String(localized: "\(title) at \(SkyFormat.time(target, model.zone)). The countdown is now on your Lock Screen.")
        } catch { return String(localized: "The countdown could not start. Please try again.") }
    }
    static func endPast() { end { $0.content.state.target < .now } }
    static func endAll() { end { _ in true } }
    private static func end(_ match: (Activity<ShootActivityAttributes>) -> Bool) {
        for id in Activity<ShootActivityAttributes>.activities.filter(match).map(\.id) {
            Task.detached { for a in Activity<ShootActivityAttributes>.activities where a.id == id { await a.end(nil, dismissalPolicy: .immediate) } }
        }
    }
}
