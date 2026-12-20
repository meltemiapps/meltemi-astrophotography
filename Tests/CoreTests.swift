// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation
import Testing
import UserNotifications
@testable import SKYatNight

private func utc(_ y: Int, _ mo: Int, _ d: Int, _ h: Int = 0, _ mi: Int = 0, _ s: Int = 0) -> Date {
    var c = Calendar(identifier: .gregorian); c.timeZone = .gmt
    return c.date(from: DateComponents(year: y, month: mo, day: d, hour: h, minute: mi, second: s))!
}
private func near(_ a: Double, _ b: Double, _ tolerance: Double) -> Bool { abs(a - b) <= tolerance }
private let eryri = Site.presets[0], laPalma = Site.presets[2], naxos = Site.presets[3]

/// The worked examples in Meeus, Astronomical Algorithms.
@Suite struct AstroEngineTests {
    @Test func julianDates() {
        #expect(near(AstroEngine.julianDate(utc(2000, 1, 1, 12)), 2_451_545.0, 1e-9))
        #expect(near(AstroEngine.julianDate(utc(1987, 4, 10)), 2_446_895.5, 1e-9))
        #expect(near(AstroEngine.julianDate(utc(1957, 10, 4, 19, 26, 24)), 2_436_116.31, 1e-6))
    }
    @Test func siderealTime() {
        #expect(near(AstroEngine.greenwichSiderealTime(utc(1987, 4, 10)), 197.693195, 1e-5))
        #expect(near(AstroEngine.greenwichSiderealTime(utc(1987, 4, 10, 19, 21)), 128.7378734, 1e-5))
        #expect(near(AstroEngine.localSiderealTime(utc(1987, 4, 10), longitude: -10), 187.693195, 1e-5))
        #expect((0..<360).contains(AstroEngine.localSiderealTime(utc(2026, 1, 1), longitude: 179)))
    }
    @Test func sunPosition() {
        let s = AstroEngine.sun(julianEphemerisDay: 2_448_908.5)
        #expect(near(s.rightAscension, 198.38083, 0.003)); #expect(near(s.declination, -7.78507, 0.003))
    }
    @Test func moonPosition() {
        let m = AstroEngine.moonEcliptic(julianEphemerisDay: 2_448_724.5)
        #expect(near(m.longitude, 133.162655, 0.02)); #expect(near(m.latitude, -3.229126, 0.01)); #expect(near(m.distance, 368_409.7, 60))
    }
    @Test func moonIllumination() {
        #expect(near(AstroEngine.moonPhase(utc(1992, 4, 12)).illumination, 0.6786, 0.002))
        #expect(AstroEngine.moonPhase(utc(1992, 4, 12)).isWaxing)
        // Total lunar eclipse of 14 March 2025 and solar eclipse of 12 August 2026.
        #expect(AstroEngine.moonPhase(utc(2025, 3, 14, 6, 59)).percent == 100)
        #expect(AstroEngine.moonPhase(utc(2026, 8, 12, 17, 46)).percent == 0)
        #expect(AstroEngine.moonPhase(utc(2026, 8, 12, 17, 46)).name == "New Moon")
    }
    @Test func altitudeAndAzimuth() {
        // Meeus example 13.b: Venus from Washington.
        let h = AstroEngine.horizontal(Equatorial(rightAscension: 347.3193375, declination: -6.719892), utc(1987, 4, 10, 19, 21), latitude: 38.921389, longitude: -77.065556)
        #expect(near(h.altitude, 15.1249, 0.01)); #expect(near(h.azimuth, 248.0337, 0.01))
    }
    @Test func winterNightInWales() throws {
        let n = AstroEngine.tonight(utc(2026, 12, 20, 15), latitude: eryri.latitude, longitude: eryri.longitude)
        let order = try [#require(n.sunset), #require(n.nauticalDusk), #require(n.astronomicalDusk), #require(n.astronomicalDawn), #require(n.nauticalDawn), #require(n.sunrise)]
        #expect(order == order.sorted())
        #expect(abs(order[0].timeIntervalSince(utc(2026, 12, 20, 15, 59))) < 5 * 60)
        for d in [order[2], order[3]] { #expect(near(AstroEngine.sunPosition(d, latitude: eryri.latitude, longitude: eryri.longitude).altitude, -18, 0.01)) }
        #expect(n.coreWindow == nil)
        #expect(try #require(n.darkness).duration > 11 * 3600)
    }
    @Test func noDarknessInAScottishJune() {
        let n = AstroEngine.tonight(utc(2026, 6, 21, 20), latitude: 55.09, longitude: -4.49)
        #expect(n.astronomicalDusk == nil); #expect(n.darkness == nil); #expect(n.moonlessDarkness == nil); #expect(n.coreWindow == nil)
        #expect(n.sunset != nil)
        #expect(AstroEngine.nextTwilight(after: utc(2026, 6, 21, 20), latitude: 55.09, longitude: -4.49) == nil)
    }
    @Test func midnightSunAndPolarNight() {
        #expect(AstroEngine.tonight(utc(2026, 6, 21), latitude: 78, longitude: 15).sunset == nil)
        let winter = AstroEngine.tonight(utc(2026, 12, 21), latitude: 78, longitude: 15)
        #expect(winter.sunrise == nil); #expect(winter.darkness != nil)
    }
    @Test func milkyWaySeasonInTheAegean() throws {
        let n = AstroEngine.tonight(utc(2026, 7, 14, 15), latitude: naxos.latitude, longitude: naxos.longitude)
        let w = try #require(n.coreWindow), dark = try #require(n.darkness)
        #expect(w.start >= dark.start && w.end <= dark.end && w.duration > 3 * 3600)
        #expect(near(try #require(n.corePeakAltitude), 90 - naxos.latitude - 29.0, 0.6))
    }
    @Test func moonlessTimeIsInsideTheDarkness() throws {
        for day in 0..<30 {
            let n = AstroEngine.tonight(utc(2026, 3, 1, 14) + Double(day) * 86400, latitude: laPalma.latitude, longitude: laPalma.longitude)
            guard let m = n.moonlessDarkness, let d = n.darkness else { continue }
            #expect(m.start >= d.start && m.end <= d.end)
            let mid = m.start + m.duration / 2
            #expect(AstroEngine.moonPosition(mid, latitude: laPalma.latitude, longitude: laPalma.longitude).altitude < 0)
        }
    }
    @Test func tonightMovesOnAtSunrise() throws {
        let before = AstroEngine.tonight(utc(2026, 12, 21, 5), latitude: eryri.latitude, longitude: eryri.longitude)
        let after = AstroEngine.tonight(utc(2026, 12, 21, 10), latitude: eryri.latitude, longitude: eryri.longitude)
        #expect(after.interval.start == before.interval.end)
    }
    @Test func nextTwilightAlternates() throws {
        let a = try #require(AstroEngine.nextTwilight(after: utc(2026, 12, 20, 12), latitude: laPalma.latitude, longitude: laPalma.longitude))
        let b = try #require(AstroEngine.nextTwilight(after: a.date + 1, latitude: laPalma.latitude, longitude: laPalma.longitude))
        #expect(a.kind == .start && b.kind == .end && b.date > a.date)
    }
}

@Suite struct CalculatorTests {
    @Test func rule500() {
        #expect(ShutterCalculator.rule500(focalLength: 20, cropFactor: 1) == 25)
        #expect(near(ShutterCalculator.rule500(focalLength: 20, cropFactor: 1.5)!, 16.667, 0.001))
        #expect(ShutterCalculator.rule500(focalLength: 0, cropFactor: 1) == nil)
    }
    @Test func npf() {
        // (35 × 2.8 + 30 × 5.9) / 20 = 13.75
        #expect(near(ShutterCalculator.npf(aperture: 2.8, pixelPitch: 5.9, focalLength: 20)!, 13.75, 1e-9))
        #expect(near(ShutterCalculator.npf(aperture: 2.8, pixelPitch: 5.9, focalLength: 20, declination: 60)!, 27.5, 1e-9))
        #expect(ShutterCalculator.npf(aperture: 2.8, pixelPitch: 5.9, focalLength: 20, declination: -60)! > 13.75)
        #expect(ShutterCalculator.npf(aperture: 2.8, pixelPitch: 5.9, focalLength: 20, declination: 90) == nil)
        #expect(ShutterCalculator.npf(aperture: 2.8, pixelPitch: 0, focalLength: 20) == nil)
    }
    @Test func sensors() {
        let crop = Dictionary(uniqueKeysWithValues: SensorFormat.all.map { ($0.id, $0.cropFactor) })
        #expect(crop["full"] == 1); #expect(near(crop["apsc"]!, 1.53, 0.01)); #expect(near(crop["canon"]!, 1.61, 0.01)); #expect(near(crop["mft"]!, 2.0, 0.01))
    }
    @Test func fieldAndScale() {
        #expect(near(ShutterCalculator.fieldOfView(36, focalLength: 14), 104.25, 0.05))
        #expect(near(ShutterCalculator.imageScale(pixelPitch: 3.76, focalLength: 400), 1.94, 0.01))
    }
    @Test func times() { #expect(ShutterCalculator.text(13.75) == "13 s"); #expect(ShutterCalculator.text(25) == "25 s") }
    @Test func dew() {
        #expect(near(DewCalculator.dewPoint(temperature: 20, humidity: 50), 9.3, 0.1))
        #expect(near(DewCalculator.dewPoint(temperature: 8, humidity: 100), 8, 0.001))
        #expect(DewCalculator.risk(temperature: 8, humidity: 95) == .high); #expect(DewCalculator.risk(temperature: 20, humidity: 40) == .low)
    }
}

@Suite struct LightPollutionTests {
    @Test func cityTable() {
        #expect(LightPollution.cities.count > 180)
        #expect(LightPollution.cities.allSatisfy { abs($0.latitude) <= 90 && abs($0.longitude) <= 180 && $0.population > 0 })
    }
    @Test func citiesAreBrightAndReservesAreDark() {
        #expect(LightPollution.bortle(latitude: 51.51, longitude: -0.13) >= 8)
        #expect(LightPollution.bortle(latitude: 35.68, longitude: 139.69) == 9)
        for s in Site.presets { #expect(s.bortle <= 4, "\(s.name) is \(s.bortle)") }
        #expect(laPalma.bortle <= 3)
    }
    @Test func thresholds() { #expect([22.0, 21.9, 21.7, 21, 20, 19, 18.5, 18, 17].map(LightPollution.bortle(brightness:)) == Array(1...9)) }
    @Test func ownValueWins() { var s = eryri; s.measuredBortle = 1; #expect(s.bortle == 1) }
    @Test func distance() { #expect(near(LightPollution.distance(51.51, -0.13, 48.86, 2.35), 343, 3)) }
}

@Suite struct GearTests {
    let repository = GearRepository()
    @Test func catalogueIsComplete() {
        #expect(repository.items.count >= 35)
        #expect(Set(repository.items.map(\.id)).count == repository.items.count)
        for c in GearCategory.allCases { for l in SkillLevel.allCases { #expect(!repository.filter(level: l, category: c).isEmpty, "\(c) \(l)") } }
        for i in repository.items {
            #expect(i.specs.count >= 2 && !i.why.isEmpty && !i.targets.isEmpty && !i.levels.isEmpty, "\(i.id)")
            #expect(i.goesWith.allSatisfy { repository.item($0) != nil })
        }
    }
    @Test func filters() {
        #expect(repository.filter().count == repository.items.count)
        #expect(repository.filter(level: .pro, category: .mount).allSatisfy { $0.levels.contains(.pro) && $0.category == .mount })
        #expect(repository.filter(search: "REDCAT 51").map(\.id) == ["redcat-51"])
        #expect(repository.filter(search: "andromeda").count > 3)
        #expect(repository.filter(search: "zzzz").isEmpty)
    }
    @Test func theory() {
        let t = TheoryModule.load()
        #expect(t.map(\.id) == ["exposure", "calibration", "scale", "alignment", "stacking"])
        #expect(t.allSatisfy { $0.sections.count >= 3 && $0.sections.allSatisfy { !$0.body.isEmpty && !$0.points.isEmpty } })
    }
}

@Suite struct AlarmTests {
    private func store() -> SkyStore { SkyStore(suite: "test-\(UUID().uuidString)") }
    private let now = utc(2026, 12, 20, 12)

    @Test func stateSurvivesSaving() {
        let s = store(); defer { s.reset() }
        #expect(s.load() == SkyState())
        var state = SkyState(); state.site = .pin(latitude: 36.5, longitude: 25.4); state.nightVision = true
        state.alarms = [ShootAlarm(kind: .dewHeater, label: "Strip on", date: now, repeats: .nightly, leadMinutes: 10, sound: .beacon)]
        s.save(state)
        #expect(s.load() == state)
    }
    @MainActor @Test func modelKeepsEdits() throws {
        let s = store(); defer { s.reset() }
        let m = AppModel(store: s, connects: false, isTest: true)
        var a = ShootAlarm(kind: .custom, label: "Leave", date: .now + 7200, followsSky: false)
        m.save(a); a.label = "Leave home"; m.save(a)
        #expect(s.load().alarms.map(\.label) == ["Leave home"])
        m.setAlarm(a.id, enabled: false); #expect(s.load().alarms[0].isEnabled == false); #expect(AlarmScheduler.plan(m.state).isEmpty)
        m.setAlarm(a.id, enabled: true); #expect(AlarmScheduler.plan(m.state).count == 1)
        m.select(naxos); #expect(AppModel(store: s, connects: false, isTest: true).site == naxos)
        m.deleteAlarm(a.id); #expect(s.load().alarms.isEmpty)
    }
    @MainActor @Test func switchingAPastAlarmOnMovesItForward() {
        let s = store(); defer { s.reset() }
        let m = AppModel(store: s, connects: false, isTest: true)
        let a = ShootAlarm(kind: .custom, date: .now - 3600, followsSky: false, isEnabled: false)
        m.save(a); m.setAlarm(a.id, enabled: true)
        #expect(m.alarms[0].date > .now); #expect(m.state.nextAlarm(after: .now) != nil)
    }
    @Test func leadTimeAndPastAlarms() {
        let a = ShootAlarm(kind: .custom, date: now + 3600, followsSky: false, leadMinutes: 30)
        #expect(a.occurrences(after: now, at: eryri) == [now + 1800])
        #expect(a.occurrences(after: now + 1800, at: eryri).isEmpty)
    }
    @Test func nightlyAlarmsFollowTheSky() throws {
        let a = ShootAlarm(kind: .twilight, repeats: .nightly)
        let dates = a.occurrences(after: now, at: laPalma)
        #expect(dates.count == 7)
        for d in dates { #expect(near(AstroEngine.sunPosition(d, latitude: laPalma.latitude, longitude: laPalma.longitude).altitude, -18, 0.02)) }
        #expect(ShootAlarm(kind: .coreRise, repeats: .nightly).occurrences(after: now, at: eryri).isEmpty)
    }
    @Test func nightlyAlarmsAtAFixedTimeKeepTheClockTime() {
        // Over the change to summer time on 29 March 2026.
        let a = ShootAlarm(kind: .custom, date: utc(2026, 3, 27, 22), repeats: .nightly, followsSky: false)
        let dates = a.occurrences(after: utc(2026, 3, 27, 23), at: eryri, limit: 3)
        #expect(dates == [utc(2026, 3, 28, 22), utc(2026, 3, 29, 21), utc(2026, 3, 30, 21)])
    }
    @Test func planStaysBelowTheSystemLimit() {
        var s = SkyState(); s.site = laPalma
        s.alarms = (0..<12).map { _ in ShootAlarm(kind: .batterySwap, repeats: .nightly) }
        let plan = AlarmScheduler.plan(s, now: now)
        #expect(plan.count == AlarmScheduler.limit); #expect(plan.map(\.date) == plan.map(\.date).sorted()); #expect(Set(plan.map(\.id)).count == plan.count)
    }
    @Test func requestFiresAtTheRightMoment() throws {
        let when = Date(timeIntervalSince1970: (Date.now.timeIntervalSince1970 + 90_000).rounded())
        let r = AlarmScheduler.request(PlannedNotification(id: "x", alarmID: UUID(), date: when, title: "T", body: "B", sound: .wakeup))
        let t = try #require(r.trigger as? UNCalendarNotificationTrigger)
        #expect(t.nextTriggerDate() == when); #expect(!t.repeats); #expect(r.content.sound != nil)
    }
    @Test func soundsAreInTheApp() { for s in AlarmSound.allCases { if let f = s.fileName { #expect(Bundle.main.url(forResource: f, withExtension: nil) != nil) } } }
    @Test func checklist() {
        let d = UserDefaults(suiteName: "checklist-test")!; defer { d.removePersistentDomain(forName: "checklist-test") }
        var l = KitChecklist.load(d); l.toggle("heater"); l.add("  Chair "); l.add("  "); l.save(d)
        #expect(KitChecklist.load(d) == l); #expect(l.extras.map(\.name) == ["Chair"]); #expect(l.total == KitChecklist.count + 1)
        l.toggle("heater"); #expect(l.ticked.isEmpty)
    }
}

@Suite struct FormatTests {
    @Test func coordinates() {
        #expect(SkyFormat.sexagesimal(53.0805, "N", "S") == "53° 04′ 49.8″ N")
        #expect(SkyFormat.sexagesimal(-17.99999999, "E", "W") == "18° 00′ 00.0″ W")
        #expect(SkyFormat.hours(197.693195) == "13:10")
    }
    @Test func privacyManifest() throws {
        let url = try #require(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
        let p = try #require(NSDictionary(contentsOf: url))
        #expect(p["NSPrivacyTracking"] as? Bool == false); #expect((p["NSPrivacyCollectedDataTypes"] as? [Any])?.isEmpty == true)
        #expect(Bundle.main.url(forResource: "LICENSE", withExtension: nil) != nil)
    }
}
