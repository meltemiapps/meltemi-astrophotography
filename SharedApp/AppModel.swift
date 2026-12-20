// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI
import WidgetKit
#if os(watchOS)
import WatchKit
#endif

/// The state behind every screen, on the iPhone, the iPad and the watch. Saving a change also updates widgets, notifications and the other device.
@Observable @MainActor
final class AppModel {
    private(set) var state: SkyState
    private(set) var tonight: NightSummary
    private(set) var samples: [SkySample] = []
    private(set) var now: Date
    private(set) var nextTwilight: (date: Date, kind: TwilightKind)?
    /// Counts up each time the watch should tap your wrist.
    private(set) var hapticCount = 0

    @ObservationIgnored private let store: SkyStore
    @ObservationIgnored private var sync: SyncService?
    @ObservationIgnored private var scheduling: Task<Void, Never>?
    @ObservationIgnored private let isTest: Bool

    var site: Site { state.site }
    var alarms: [ShootAlarm] { state.alarms }
    var zone: TimeZone { state.site.timeZone }

    init(store: SkyStore = .shared, connects: Bool = true, isTest: Bool = false) {
        self.store = store; self.isTest = isTest
        let s = store.load(), d = Date.now
        state = s; now = d
        tonight = AstroEngine.tonight(d, latitude: s.site.latitude, longitude: s.site.longitude)
        recompute()
        if connects && !isTest {
            sync = SyncService(received: { [weak self] in self?.receive($0) },
                               ready: { [weak self] in guard let self, self.state.updated.timeIntervalSince1970 > 0 else { return }; self.sync?.send(self.state) },
                               haptic: { [weak self] in self?.playHaptic() })
        }
    }

    /// Called every minute and when the app comes to the front.
    func tick(_ date: Date = .now) {
        now = date
        if date > (tonight.sunrise ?? tonight.interval.end) || !tonight.interval.contains(date) || (nextTwilight.map { $0.date <= date } ?? false) { recompute() }
    }
    func refresh() { now = .now; recompute(); replan() }

    private func recompute() {
        let s = state.site
        tonight = AstroEngine.tonight(now, latitude: s.latitude, longitude: s.longitude)
        samples = AstroEngine.samples(tonight.interval, step: 600, latitude: s.latitude, longitude: s.longitude)
        nextTwilight = AstroEngine.nextTwilight(after: now, latitude: s.latitude, longitude: s.longitude)
    }

    // MARK: Changes

    private func change(_ edit: (inout SkyState) -> Void) {
        var s = state; edit(&s)
        guard s != state else { return }
        let moved = s.site != state.site
        s.updated = .now; state = s
        if moved { recompute() }
        commit(); sync?.send(s)
    }
    private func commit() { store.save(state); WidgetCenter.shared.reloadAllTimelines(); replan() }
    private func receive(_ s: SkyState) {
        guard s.updated > state.updated else { return }
        state = s; now = .now; recompute(); commit()
    }
    private func replan() {
        #if os(iOS)
        guard !isTest else { return }
        let plan = AlarmScheduler.plan(state)
        scheduling?.cancel()
        scheduling = Task { await AlarmScheduler.schedule(plan) }
        #endif
    }

    func select(_ site: Site) { change { $0.site = site } }
    func setBortle(_ value: Int?) { change { $0.site.measuredBortle = value } }
    func setNightVision(_ on: Bool) { change { $0.nightVision = on } }
    func save(_ alarm: ShootAlarm) {
        change { s in
            if let i = s.alarms.firstIndex(where: { $0.id == alarm.id }) { s.alarms[i] = alarm } else { s.alarms.append(alarm) }
        }
    }
    func deleteAlarm(_ id: UUID) { change { $0.alarms.removeAll { $0.id == id } } }
    func setAlarm(_ id: UUID, enabled: Bool) {
        change { s in
            guard let i = s.alarms.firstIndex(where: { $0.id == id }) else { return }
            s.alarms[i].isEnabled = enabled
            // Switching a past one-time alarm back on moves it to the next time it makes sense.
            if enabled && s.alarms[i].next(after: .now, at: s.site) == nil { s.alarms[i].date = Self.suggestedDate(s.alarms[i].kind, lead: s.alarms[i].leadMinutes, at: s.site, old: s.alarms[i].date) }
        }
    }

    /// The next time this kind of event happens here, or the old clock time on the coming day.
    static func suggestedDate(_ kind: AlarmKind, lead: Int = 0, at site: Site, old: Date? = nil, now: Date = .now) -> Date {
        let probe = ShootAlarm(kind: kind, repeats: .nightly, leadMinutes: lead)
        if kind.followsSky, let d = probe.next(after: now, at: site) { return d + Double(lead) * 60 }
        guard let old else { return Date(timeIntervalSinceReferenceDate: ((now.timeIntervalSinceReferenceDate + 3600) / 300).rounded(.up) * 300) }
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = site.timeZone
        return calendar.nextDate(after: now + Double(lead) * 60, matching: calendar.dateComponents([.hour, .minute], from: old), matchingPolicy: .nextTime) ?? now + 3600
    }

    /// Tries the watch first, then this device.
    func previewHaptic() -> Bool { sync?.previewHaptic() ?? false }
    private func playHaptic() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.notification)
        #endif
        hapticCount += 1
    }
}
