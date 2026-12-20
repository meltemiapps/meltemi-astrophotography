// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

enum AlarmKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case twilight, coreRise, polarAlignment, dewHeater, batterySwap, custom
    var id: String { rawValue }
    var title: String {
        switch self {
        case .twilight: String(localized: "Astronomical twilight ends")
        case .coreRise: String(localized: "Milky Way core rise")
        case .polarAlignment: String(localized: "Polar alignment window")
        case .dewHeater: String(localized: "Dew heater check")
        case .batterySwap: String(localized: "Battery swap")
        case .custom: String(localized: "My own reminder")
        }
    }
    var symbol: String {
        switch self {
        case .twilight: "moon.stars.fill"
        case .coreRise: "sparkles"
        case .polarAlignment: "scope"
        case .dewHeater: "humidity.fill"
        case .batterySwap: "battery.50percent"
        case .custom: "bell.fill"
        }
    }
    var message: String {
        switch self {
        case .twilight: String(localized: "The sky is fully dark. Take a test frame and check focus.")
        case .coreRise: String(localized: "The galactic centre is high enough to shoot. Look towards the south from the northern hemisphere.")
        case .polarAlignment: String(localized: "The pole star is out. Level the tripod and align the mount.")
        case .dewHeater: String(localized: "Switch on the dew heater before the lens reaches the dew point.")
        case .batterySwap: String(localized: "Change the camera battery between exposures and check the free space on the card.")
        case .custom: String(localized: "Your shooting reminder.")
        }
    }
    var followsSky: Bool { self != .custom }

    /// The moment this kind belongs to on a given night, or nil when it does not happen.
    func moment(in n: NightSummary) -> Date? {
        switch self {
        case .twilight: n.astronomicalDusk
        case .coreRise: n.coreWindow?.start
        case .polarAlignment: n.nauticalDusk ?? n.sunset
        case .dewHeater: n.sunset
        case .batterySwap: (n.astronomicalDusk ?? n.nauticalDusk ?? n.sunset).map { $0 + 2 * 3600 }
        case .custom: nil
        }
    }
}

enum AlarmSound: String, Codable, CaseIterable, Identifiable, Sendable {
    case starlight, beacon, wakeup, system
    var id: String { rawValue }
    var title: String {
        switch self {
        case .starlight: String(localized: "Starlight (soft)")
        case .beacon: String(localized: "Beacon (medium)")
        case .wakeup: String(localized: "Wake up (26 seconds)")
        case .system: String(localized: "Device default")
        }
    }
    var fileName: String? { self == .system ? nil : rawValue + ".wav" }
}

struct ShootAlarm: Codable, Equatable, Identifiable, Sendable {
    enum Repeat: String, Codable, CaseIterable, Sendable { case once, nightly }
    var id = UUID()
    var kind = AlarmKind.twilight
    /// Your own title. Empty means the kind's title.
    var label = ""
    var date = Date.now
    var repeats = Repeat.once
    /// With a nightly alarm, work the time out again for each night from the sky at the chosen place.
    var followsSky = true
    var leadMinutes = 0
    var sound = AlarmSound.starlight
    var isEnabled = true

    var title: String { label.isEmpty ? kind.title : label }

    /// Every time this alarm should ring after `now`, at most `limit` of them, with the lead time taken off.
    func occurrences(after now: Date, at site: Site, limit: Int = 7) -> [Date] {
        guard isEnabled, limit > 0 else { return [] }
        let lead = Double(leadMinutes) * 60
        guard repeats == .nightly else { return date - lead > now ? [date - lead] : [] }
        if followsSky && kind.followsSky {
            var found: [Date] = [], noon = AstroEngine.solarNoon(before: now, longitude: site.longitude)
            for _ in 0...limit where found.count < limit {
                let n = AstroEngine.night(startingAt: noon, latitude: site.latitude, longitude: site.longitude)
                if let d = kind.moment(in: n), d - lead > now { found.append(d - lead) }
                noon += 86400
            }
            return found
        }
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = site.timeZone
        let time = calendar.dateComponents([.hour, .minute], from: date - lead)
        var found: [Date] = [], from = now
        while found.count < limit, let next = calendar.nextDate(after: from, matching: time, matchingPolicy: .nextTime) { found.append(next); from = next }
        return found
    }
    func next(after now: Date, at site: Site) -> Date? { occurrences(after: now, at: site, limit: 1).first }
}

/// What the app, the widgets and the watch share.
struct SkyState: Codable, Equatable, Sendable {
    var site = Site.fallback
    var alarms: [ShootAlarm] = []
    var nightVision = false
    /// The newest copy wins when the iPhone and the watch differ.
    var updated = Date(timeIntervalSince1970: 0)

    func nextAlarm(after now: Date) -> (alarm: ShootAlarm, date: Date)? {
        alarms.compactMap { a in a.next(after: now, at: site).map { (a, $0) } }.min { $0.1 < $1.1 }.map { (alarm: $0.0, date: $0.1) }
    }
}

/// Keeps the state in the App Group, so widgets and complications read the same data.
struct SkyStore: Sendable {
    static let group = "group.uk.co.meltemiapps.skyatnight"
    static let shared = SkyStore(suite: group)
    let suite: String
    private var defaults: UserDefaults { UserDefaults(suiteName: suite) ?? .standard }

    func load() -> SkyState {
        guard let data = defaults.data(forKey: "state"), let s = try? JSONDecoder().decode(SkyState.self, from: data) else { return SkyState() }
        return s
    }
    func save(_ s: SkyState) { if let data = try? JSONEncoder().encode(s) { defaults.set(data, forKey: "state") } }
    func reset() { defaults.removePersistentDomain(forName: suite) }
}
