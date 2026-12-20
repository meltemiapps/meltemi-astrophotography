// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

/// A place to shoot from.
struct Site: Codable, Equatable, Hashable, Identifiable, Sendable {
    enum Kind: String, Codable, Sendable { case preset, pin, live }
    var id: String
    var name: String
    var latitude: Double
    var longitude: Double
    var kind: Kind
    /// For example "International Dark Sky Reserve". Empty for your own places.
    var designation = ""
    /// Set for presets, so that times are shown in local time there. Nil means the time zone of this device.
    var timeZoneID: String?
    /// Your own Bortle class, when you have judged or measured the sky yourself.
    var measuredBortle: Int?

    var timeZone: TimeZone { timeZoneID.flatMap(TimeZone.init(identifier:)) ?? .current }
    var bortle: Int { measuredBortle ?? LightPollution.bortle(latitude: latitude, longitude: longitude) }
    var displayName: String {
        switch kind {
        case .preset: name
        case .pin: String(localized: "Dropped pin")
        case .live: String(localized: "My location")
        }
    }

    static func pin(latitude: Double, longitude: Double) -> Site {
        Site(id: "pin", name: "", latitude: max(-90, min(90, latitude)), longitude: max(-180, min(180, longitude)), kind: .pin)
    }
    static func live(latitude: Double, longitude: Double) -> Site { Site(id: "live", name: "", latitude: latitude, longitude: longitude, kind: .live) }

    /// Rough distance in kilometres.
    func distance(latitude la: Double, longitude lo: Double) -> Double { LightPollution.distance(latitude, longitude, la, lo) }

    static let presets: [Site] = [
        Site(id: "eryri", name: "Eryri / Snowdonia", latitude: 53.0805, longitude: -4.0213, kind: .preset, designation: String(localized: "International Dark Sky Reserve, Wales"), timeZoneID: "Europe/London"),
        Site(id: "galloway", name: "Galloway Forest", latitude: 55.0920, longitude: -4.4860, kind: .preset, designation: String(localized: "International Dark Sky Park, Scotland"), timeZoneID: "Europe/London"),
        Site(id: "lapalma", name: "Roque de los Muchachos, La Palma", latitude: 28.7542, longitude: -17.8850, kind: .preset, designation: String(localized: "Starlight Reserve, 2,396 m, Canary Islands"), timeZoneID: "Atlantic/Canary"),
        Site(id: "cyclades", name: "Naxos, Cyclades", latitude: 37.0310, longitude: 25.5030, kind: .preset, designation: String(localized: "Dark island sky on Mount Zas, Aegean"), timeZoneID: "Europe/Athens"),
        Site(id: "kielder", name: "Kielder, Northumberland", latitude: 55.2320, longitude: -2.6160, kind: .preset, designation: String(localized: "International Dark Sky Park, England"), timeZoneID: "Europe/London"),
        Site(id: "ainos", name: "Mount Ainos, Kefalonia", latitude: 38.1390, longitude: 20.6730, kind: .preset, designation: String(localized: "International Dark Sky Park, Greece"), timeZoneID: "Europe/Athens")
    ]
    static let fallback = presets[0]
}

enum SkyFormat {
    /// "53.0805° N, 4.0213° W"
    static func coordinates(_ latitude: Double, _ longitude: Double) -> String {
        "\(decimal(latitude, "N", "S")), \(decimal(longitude, "E", "W"))"
    }
    static func decimal(_ v: Double, _ plus: String, _ minus: String) -> String {
        abs(v).formatted(.number.precision(.fractionLength(4)).grouping(.never)) + "° " + (v < 0 ? minus : plus)
    }
    /// 53° 04′ 49.8″ N
    static func sexagesimal(_ v: Double, _ plus: String, _ minus: String) -> String {
        let tenths = Int((abs(v) * 36000).rounded())
        return String(format: "%d° %02d′ %02d.%d″ ", tenths / 36000, tenths / 600 % 60, tenths / 10 % 60, tenths % 10) + (v < 0 ? minus : plus)
    }
    /// Sidereal time in hours and minutes.
    static func hours(_ degrees: Double) -> String {
        let m = Int((degrees * 4).rounded(.down)) % 1440
        return String(format: "%02d:%02d", m / 60, m % 60)
    }
    static func time(_ d: Date?, _ zone: TimeZone) -> String {
        guard let d else { return "–" }
        var f = Date.FormatStyle(date: .omitted, time: .shortened); f.timeZone = zone
        return d.formatted(f)
    }
    static func day(_ d: Date, _ zone: TimeZone) -> String {
        var f = Date.FormatStyle().weekday(.abbreviated).day().month(.abbreviated); f.timeZone = zone
        return d.formatted(f)
    }
    static func duration(_ t: TimeInterval) -> String {
        Duration.seconds((t / 60).rounded() * 60).formatted(.units(allowed: [.hours, .minutes], width: .narrow))
    }
    static func range(_ i: DateInterval?, _ zone: TimeZone) -> String? { i.map { "\(time($0.start, zone)) – \(time($0.end, zone))" } }
}
