// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

/// Position of a body on the sky, in degrees.
struct Equatorial: Equatable, Sendable { var rightAscension: Double; var declination: Double }
struct Horizontal: Equatable, Sendable { var altitude: Double; var azimuth: Double }

struct MoonPhase: Equatable, Sendable {
    /// Lit part of the disc, 0...1.
    var illumination: Double
    /// Moon's ecliptic longitude minus the Sun's: 0 new, 90 first quarter, 180 full, 270 last quarter.
    var elongation: Double
    var isWaxing: Bool { elongation < 180 }
    var percent: Int { Int((illumination * 100).rounded()) }
    var name: String {
        switch elongation {
        case ..<6, 354...: String(localized: "New Moon")
        case ..<84: String(localized: "Waxing crescent")
        case ..<96: String(localized: "First quarter")
        case ..<174: String(localized: "Waxing gibbous")
        case ..<186: String(localized: "Full Moon")
        case ..<264: String(localized: "Waning gibbous")
        case ..<276: String(localized: "Last quarter")
        default: String(localized: "Waning crescent")
        }
    }
}

/// Everything about one night at one place. A night runs from one local solar noon to the next.
/// An event that does not happen that night is nil, for example astronomical darkness in a Scottish June.
struct NightSummary: Equatable, Sendable {
    var interval: DateInterval
    var sunset: Date?, sunrise: Date?
    var nauticalDusk: Date?, nauticalDawn: Date?
    var astronomicalDusk: Date?, astronomicalDawn: Date?
    var moonrise: Date?, moonset: Date?
    var phase: MoonPhase
    /// Full darkness, whatever the Moon does.
    var darkness: DateInterval?
    /// Longest stretch of full darkness with the Moon below the horizon.
    var moonlessDarkness: DateInterval?
    /// Full darkness with the galactic centre at least `AstroEngine.coreAltitude` degrees up.
    var coreWindow: DateInterval?
    var corePeakAltitude: Double?
}

/// The altitudes behind the night chart.
struct SkySample: Equatable, Sendable { var date: Date; var sun: Double; var moon: Double; var core: Double }

enum TwilightKind: String, Codable, Sendable {
    case start, end
    var title: String { self == .start ? String(localized: "Full darkness starts") : String(localized: "Full darkness ends") }
    var shortTitle: String { self == .start ? String(localized: "Dark from") : String(localized: "Dark until") }
}

/// Sun, Moon and Milky Way positions, worked out on the device. Formulas: Jean Meeus, Astronomical Algorithms, 2nd edition,
/// chapters 7, 12, 13, 25, 47 and 48, with the Moon's series shortened to its largest terms (about 0.02 degrees).
enum AstroEngine {
    /// Altitude at which the galactic centre counts as usable. From Britain it never gets above about 10 degrees.
    static let coreAltitude = 5.0
    static let horizon = -0.833
    private static let deltaT = 69.0 / 86400       // terrestrial time minus universal time, in days, for the 2020s
    private static let rad = Double.pi / 180

    static func normalized(_ degrees: Double) -> Double { let r = degrees.truncatingRemainder(dividingBy: 360); return r < 0 ? r + 360 : r }
    private static func sind(_ x: Double) -> Double { sin(x * rad) }
    private static func cosd(_ x: Double) -> Double { cos(x * rad) }

    // MARK: Time

    static func julianDate(_ date: Date) -> Double { date.timeIntervalSince1970 / 86400 + 2_440_587.5 }

    /// Greenwich mean sidereal time in degrees.
    static func greenwichSiderealTime(_ date: Date) -> Double {
        let jd = julianDate(date), t = (jd - 2_451_545) / 36525
        return normalized(280.46061837 + 360.98564736629 * (jd - 2_451_545) + 0.000387933 * t * t - t * t * t / 38_710_000)
    }
    /// Local mean sidereal time in degrees. Divide by 15 for hours.
    static func localSiderealTime(_ date: Date, longitude: Double) -> Double { normalized(greenwichSiderealTime(date) + longitude) }

    // MARK: Positions

    private static func obliquity(_ t: Double) -> Double { 23.4392911 - 0.0130042 * t }

    private static func equatorial(longitude: Double, latitude: Double, _ t: Double) -> Equatorial {
        let e = obliquity(t)
        let ra = atan2(sind(longitude) * cosd(e) - tan(latitude * rad) * sind(e), cosd(longitude)) / rad
        let dec = asin(sind(latitude) * cosd(e) + cosd(latitude) * sind(e) * sind(longitude)) / rad
        return Equatorial(rightAscension: normalized(ra), declination: dec)
    }

    static func sunLongitude(julianEphemerisDay jde: Double) -> Double {
        let t = (jde - 2_451_545) / 36525
        let l0 = 280.46646 + 36000.76983 * t + 0.0003032 * t * t, m = 357.52911 + 35999.05029 * t - 0.0001537 * t * t
        let c = (1.914602 - 0.004817 * t - 0.000014 * t * t) * sind(m) + (0.019993 - 0.000101 * t) * sind(2 * m) + 0.000289 * sind(3 * m)
        return normalized(l0 + c - 0.00569 - 0.00478 * sind(125.04 - 1934.136 * t))
    }
    static func sun(julianEphemerisDay jde: Double) -> Equatorial {
        equatorial(longitude: sunLongitude(julianEphemerisDay: jde), latitude: 0, (jde - 2_451_545) / 36525)
    }
    static func sun(_ date: Date) -> Equatorial { sun(julianEphemerisDay: julianDate(date) + deltaT) }

    // D, M, M', F, longitude (1e-6 degrees), distance (metres)
    private static let moonTerms: [(Double, Double, Double, Double, Double, Double)] = [
        (0, 0, 1, 0, 6288774, -20905355), (2, 0, -1, 0, 1274027, -3699111), (2, 0, 0, 0, 658314, -2955968), (0, 0, 2, 0, 213618, -569925),
        (0, 1, 0, 0, -185116, 48888), (0, 0, 0, 2, -114332, -3149), (2, 0, -2, 0, 58793, 246158), (2, -1, -1, 0, 57066, -152138),
        (2, 0, 1, 0, 53322, -170733), (2, -1, 0, 0, 45758, -204586), (0, 1, -1, 0, -40923, -129620), (1, 0, 0, 0, -34720, 108743),
        (0, 1, 1, 0, -30383, 104755), (2, 0, 0, -2, 15327, 10321), (0, 0, 1, 2, -12528, 0), (0, 0, 1, -2, 10980, 79661),
        (4, 0, -1, 0, 10675, -34782), (0, 0, 3, 0, 10034, -23210), (4, 0, -2, 0, 8548, -21636), (2, 1, -1, 0, -7888, 24208),
        (2, 1, 0, 0, -6766, 30824), (1, 0, -1, 0, -5163, -8379), (1, 1, 0, 0, 4987, -16675), (2, -1, 1, 0, 4036, -12831),
        (2, 0, 2, 0, 3994, -10445), (4, 0, 0, 0, 3861, -11650), (2, 0, -3, 0, 3665, 14403), (0, 1, -2, 0, -2689, -7003),
        (2, 0, -1, 2, -2602, 0), (2, -1, -2, 0, 2390, 10056), (1, 0, 1, 0, -2348, 6322), (2, -2, 0, 0, 2236, -9884)
    ]
    // D, M, M', F, latitude (1e-6 degrees)
    private static let moonLatitudeTerms: [(Double, Double, Double, Double, Double)] = [
        (0, 0, 0, 1, 5128122), (0, 0, 1, 1, 280602), (0, 0, 1, -1, 277693), (2, 0, 0, -1, 173237), (2, 0, -1, 1, 55413), (2, 0, -1, -1, 46271),
        (2, 0, 0, 1, 32573), (0, 0, 2, 1, 17198), (2, 0, 1, -1, 9266), (0, 0, 2, -1, 8822), (2, -1, 0, -1, 8216), (2, 0, -2, -1, 4324),
        (2, 0, 1, 1, 4200), (2, 1, 0, -1, -3359), (2, -1, -1, 1, 2463), (2, -1, 0, 1, 2211), (2, -1, -1, -1, 2065), (0, 1, -1, -1, -1870),
        (4, 0, -1, -1, 1828), (0, 1, 0, 1, -1794)
    ]

    /// Ecliptic longitude and latitude in degrees, distance in kilometres.
    static func moonEcliptic(julianEphemerisDay jde: Double) -> (longitude: Double, latitude: Double, distance: Double) {
        let t = (jde - 2_451_545) / 36525
        let l = normalized(218.3164477 + 481267.88123421 * t - 0.0015786 * t * t)
        let d = normalized(297.8501921 + 445267.1114034 * t - 0.0018819 * t * t)
        let m = normalized(357.5291092 + 35999.0502909 * t - 0.0001536 * t * t)
        let mp = normalized(134.9633964 + 477198.8675055 * t + 0.0087414 * t * t)
        let f = normalized(93.2720950 + 483202.0175233 * t - 0.0036539 * t * t)
        let e = 1 - 0.002516 * t - 0.0000074 * t * t
        let a1 = 119.75 + 131.849 * t, a2 = 53.09 + 479264.290 * t, a3 = 313.45 + 481266.484 * t
        func weight(_ m: Double) -> Double { abs(m) == 2 ? e * e : abs(m) == 1 ? e : 1 }
        var lon = 3958 * sind(a1) + 1962 * sind(l - f) + 318 * sind(a2), r = 0.0
        for k in moonTerms {
            let arg = k.0 * d + k.1 * m + k.2 * mp + k.3 * f, w = weight(k.1)
            lon += k.4 * w * sind(arg); r += k.5 * w * cosd(arg)
        }
        var lat = -2235 * sind(l) + 382 * sind(a3) + 175 * sind(a1 - f) + 175 * sind(a1 + f) + 127 * sind(l - mp) - 115 * sind(l + mp)
        for k in moonLatitudeTerms { lat += k.4 * weight(k.1) * sind(k.0 * d + k.1 * m + k.2 * mp + k.3 * f) }
        return (normalized(l + lon / 1e6), lat / 1e6, 385000.56 + r / 1000)
    }
    static func moon(_ date: Date) -> (position: Equatorial, distance: Double) {
        let jde = julianDate(date) + deltaT, m = moonEcliptic(julianEphemerisDay: jde)
        return (equatorial(longitude: m.longitude, latitude: m.latitude, (jde - 2_451_545) / 36525), m.distance)
    }

    static func moonPhase(_ date: Date) -> MoonPhase {
        let jde = julianDate(date) + deltaT, m = moonEcliptic(julianEphemerisDay: jde), s = sunLongitude(julianEphemerisDay: jde)
        let separation = acos(max(-1, min(1, cosd(m.latitude) * cosd(m.longitude - s)))), sunDistance = 149_597_870.0
        let phaseAngle = atan2(sunDistance * sin(separation), m.distance - sunDistance * cos(separation))
        return MoonPhase(illumination: (1 + cos(phaseAngle)) / 2, elongation: normalized(m.longitude - s))
    }

    /// Sagittarius A*, moved from J2000 to the date.
    static func galacticCentre(_ date: Date) -> Equatorial {
        let years = (julianDate(date) - 2_451_545) / 365.25, ra = 266.4168, dec = -29.0078
        return Equatorial(rightAscension: ra + (3.07496 + 1.33621 * sind(ra) * tan(dec * rad)) * 15 / 3600 * years,
                          declination: dec + 20.0431 / 3600 * cosd(ra) * years)
    }

    /// Azimuth runs from north through east.
    static func horizontal(_ p: Equatorial, _ date: Date, latitude: Double, longitude: Double) -> Horizontal {
        let h = localSiderealTime(date, longitude: longitude) - p.rightAscension
        let alt = asin(max(-1, min(1, sind(latitude) * sind(p.declination) + cosd(latitude) * cosd(p.declination) * cosd(h)))) / rad
        let az = atan2(sind(h), cosd(h) * sind(latitude) - tan(p.declination * rad) * cosd(latitude)) / rad + 180
        return Horizontal(altitude: alt, azimuth: normalized(az))
    }

    static func sunPosition(_ date: Date, latitude: Double, longitude: Double) -> Horizontal {
        horizontal(sun(date), date, latitude: latitude, longitude: longitude)
    }
    /// As seen from the ground: the Moon is close enough for parallax to lower it by up to one degree.
    static func moonPosition(_ date: Date, latitude: Double, longitude: Double) -> Horizontal {
        let m = moon(date)
        var h = horizontal(m.position, date, latitude: latitude, longitude: longitude)
        h.altitude -= asin(6378.14 / m.distance * cosd(h.altitude)) / rad
        return h
    }
    static func corePosition(_ date: Date, latitude: Double, longitude: Double) -> Horizontal {
        horizontal(galacticCentre(date), date, latitude: latitude, longitude: longitude)
    }

    // MARK: A night

    /// The noon-to-noon night that matters now: the current one until sunrise, then the coming one.
    static func tonight(_ now: Date, latitude: Double, longitude: Double) -> NightSummary {
        let first = night(startingAt: solarNoon(before: now, longitude: longitude), latitude: latitude, longitude: longitude)
        if let sunrise = first.sunrise, now > sunrise { return night(startingAt: first.interval.end, latitude: latitude, longitude: longitude) }
        return first
    }

    /// Mean solar noon at this longitude, at or before the date.
    static func solarNoon(before date: Date, longitude: Double) -> Date {
        let noon = 43200 - longitude * 240                                     // seconds after 0h UT
        return Date(timeIntervalSince1970: ((date.timeIntervalSince1970 - noon) / 86400).rounded(.down) * 86400 + noon)
    }

    static func samples(_ interval: DateInterval, step: TimeInterval, latitude: Double, longitude: Double) -> [SkySample] {
        let count = Int((interval.duration / step).rounded(.up))
        return (0...count).map { i in
            let d = interval.start + min(interval.duration, Double(i) * step)
            return SkySample(date: d, sun: sunPosition(d, latitude: latitude, longitude: longitude).altitude,
                             moon: moonPosition(d, latitude: latitude, longitude: longitude).altitude,
                             core: corePosition(d, latitude: latitude, longitude: longitude).altitude)
        }
    }

    static func night(startingAt noon: Date, latitude: Double, longitude: Double) -> NightSummary {
        let interval = DateInterval(start: noon, duration: 86400)
        let s = samples(interval, step: 600, latitude: latitude, longitude: longitude)
        func exact(_ d: Date) -> SkySample {
            SkySample(date: d, sun: sunPosition(d, latitude: latitude, longitude: longitude).altitude,
                      moon: moonPosition(d, latitude: latitude, longitude: longitude).altitude,
                      core: corePosition(d, latitude: latitude, longitude: longitude).altitude)
        }
        func refine(_ a: Date, _ b: Date, _ f: (SkySample) -> Double) -> Date {
            var lo = a, hi = b
            let rising = f(exact(hi)) > 0
            for _ in 0..<14 {
                let mid = lo + hi.timeIntervalSince(lo) / 2
                if (f(exact(mid)) > 0) == rising { hi = mid } else { lo = mid }
            }
            return hi
        }
        func crossing(rising: Bool, _ f: (SkySample) -> Double) -> Date? {
            for i in 1..<s.count where (f(s[i - 1]) > 0) != rising && (f(s[i]) > 0) == rising { return refine(s[i - 1].date, s[i].date, f) }
            return nil
        }
        /// Longest stretch in which f stays above zero.
        func window(_ f: (SkySample) -> Double) -> DateInterval? {
            var best: DateInterval?, start: Date? = f(s[0]) > 0 ? s[0].date : nil
            func close(_ end: Date) {
                if let b = start, end > b, end.timeIntervalSince(b) > best?.duration ?? 0 { best = DateInterval(start: b, end: end) }
                start = nil
            }
            for i in 1..<s.count {
                let was = f(s[i - 1]) > 0, now = f(s[i]) > 0
                if !was && now { start = refine(s[i - 1].date, s[i].date, f) }
                if was && !now { close(refine(s[i - 1].date, s[i].date, f)) }
            }
            close(interval.end)
            return best
        }
        let core = window { min($0.core - coreAltitude, -18 - $0.sun) }
        let peak = core.map { w in s.filter { w.contains($0.date) }.map(\.core).max() ?? exact(w.start).core }
        return NightSummary(
            interval: interval,
            sunset: crossing(rising: false) { $0.sun - horizon }, sunrise: crossing(rising: true) { $0.sun - horizon },
            nauticalDusk: crossing(rising: false) { $0.sun + 12 }, nauticalDawn: crossing(rising: true) { $0.sun + 12 },
            astronomicalDusk: crossing(rising: false) { $0.sun + 18 }, astronomicalDawn: crossing(rising: true) { $0.sun + 18 },
            moonrise: crossing(rising: true) { $0.moon - horizon }, moonset: crossing(rising: false) { $0.moon - horizon },
            phase: moonPhase(noon + 43200),
            darkness: window { -18 - $0.sun }, moonlessDarkness: window { min(-18 - $0.sun, horizon - $0.moon) },
            coreWindow: core, corePeakAltitude: peak)
    }

    /// The next time full darkness starts or ends, looking up to three nights ahead.
    static func nextTwilight(after now: Date, latitude: Double, longitude: Double) -> (date: Date, kind: TwilightKind)? {
        var noon = solarNoon(before: now, longitude: longitude)
        for _ in 0..<4 {
            let n = night(startingAt: noon, latitude: latitude, longitude: longitude)
            if let d = n.astronomicalDusk, d > now { return (d, .start) }
            if let d = n.astronomicalDawn, d > now { return (d, .end) }
            noon += 86400
        }
        return nil
    }
}
