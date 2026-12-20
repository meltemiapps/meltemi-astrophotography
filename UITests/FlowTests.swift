// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import CoreLocation
import XCTest

@MainActor
final class FlowTests: XCTestCase {
    private var app: XCUIApplication!
    override func setUp() async throws { continueAfterFailure = false }

    private func launch(_ extra: String...) {
        app = XCUIApplication()
        app.launchArguments = ["-uitest", "-AppleLanguages", "(en)", "-AppleLocale", "en_GB"] + extra
        app.launch()
    }
    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
    private func see(_ id: String, _ timeout: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element(id).waitForExistence(timeout: timeout), "\(id) is missing", file: file, line: line)
    }
    private func reveal(_ id: String) {
        for _ in 0..<10 where !(element(id).exists && element(id).isHittable) { app.swipeUp(velocity: 700) }
    }
    private func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        if !element(id).waitForExistence(timeout: 5) { reveal(id) }
        see(id, file: file, line: line); reveal(id)
        XCTAssertTrue(element(id).isHittable, "\(id) cannot be tapped", file: file, line: line)
        element(id).tap()
    }
    /// Chips in a row that scrolls sideways.
    private func tapChip(_ id: String, row: String) {
        see(row); reveal(row)
        let y = element(row).frame.midY / app.frame.height
        for _ in 0..<6 where !(element(id).exists && element(id).isHittable && element(id).frame.midX < app.frame.width) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: y)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: y)))
        }
        element(id).tap()
    }
    private func go(_ tab: String) {
        let bar = app.tabBars.buttons[tab].firstMatch
        if bar.waitForExistence(timeout: 4) { bar.tap() } else { app.buttons[tab].firstMatch.tap() }
    }
    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }

    func testTonight() {
        launch()
        see("headline"); see("coordinates")
        XCTAssertEqual(element("coordinates").label, "53.0805° N, 4.0213° W")
        sleep(3); shot("01-tonight")
        tapChip("site-lapalma", row: "my-location")
        expectation(for: NSPredicate(format: "label == '28.7542° N, 17.8850° W'"), evaluatedWith: element("coordinates")); waitForExpectations(timeout: 5)
        reveal("bortle"); shot("02-tonight-cards")
        reveal("start-activity"); shot("03-tonight-times")
    }

    func testDropAPinOnTheLargeMap() {
        launch()
        tap("large-map"); see("close-map"); sleep(4); shot("04-map")
        let before = element("coordinates").label
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.3)).tap()
        XCTAssertTrue(app.staticTexts["Dropped pin"].firstMatch.waitForExistence(timeout: 6))
        XCTAssertNotEqual(element("coordinates").label, before)
        shot("05-map-pin")
        tap("close-map"); see("headline")
    }

    func testMyLocation() {
        XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: 36.4618, longitude: 25.3753))
        launch(); tap("my-location")
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow While Using App"]
        if allow.waitForExistence(timeout: 6) { allow.tap() }
        expectation(for: NSPredicate(format: "label == '36.4618° N, 25.3753° E'"), evaluatedWith: element("coordinates")); waitForExpectations(timeout: 20)
        XCTAssertTrue(app.staticTexts["Live"].exists)
        reveal("coordinates"); sleep(2); shot("19-my-location")
    }

    func testGear() {
        launch(); go("Gear"); see("category-all"); sleep(1); shot("06-gear")
        tapChip("category-telescope", row: "category-all")
        XCTAssertTrue(element("gear-evostar-72").waitForExistence(timeout: 5)); XCTAssertFalse(element("gear-seestar-s50").exists)
        app.segmentedControls.buttons["Pro"].tap()
        XCTAssertTrue(element("gear-evostar-72").waitForNonExistence(timeout: 5))
        tap("gear-esprit-100"); XCTAssertTrue(app.staticTexts["Why it is recommended"].waitForExistence(timeout: 5)); sleep(1); shot("07-gear-detail")
    }

    func testAlarm() {
        launch(); go("Alarms"); see("add-twilight"); sleep(1); shot("08-alarms-empty")
        tap("add-twilight")
        see("save-alarm"); sleep(1); shot("09-alarm-editor")
        element("alarm-label").tap(); element("alarm-label").typeText("Milky Way shoot\n")
        tap("save-alarm")
        see("alarm-twilight"); XCTAssertTrue(element("alarm-twilight").label.contains("Milky Way shoot"), element("alarm-twilight").label)
        let toggle = app.switches["toggle-twilight"].firstMatch
        XCTAssertEqual(toggle.value as? String, "1")
        (toggle.switches.firstMatch.exists ? toggle.switches.firstMatch : toggle).tap()
        expectation(for: NSPredicate(format: "value == '0'"), evaluatedWith: toggle); waitForExpectations(timeout: 5)
        shot("10-alarms")
        element("alarm-twilight").tap(); tap("delete-alarm")
        XCTAssertTrue(app.staticTexts["No alarms yet"].waitForExistence(timeout: 5))
    }

    func testFieldGuide() {
        launch("-calc-focal", "20", "-calc-aperture", "2.8", "-calc-format", "full", "-calc-pitch", "5.9", "-calc-declination", "0"); go("Field Guide")
        see("npf-result"); XCTAssertEqual(element("npf-result").label, "13 s"); XCTAssertEqual(element("rule500-result").label, "25 s")
        sleep(1); shot("11-shutter")
        app.buttons["Conditions"].firstMatch.tap(); see("dew-point"); sleep(1); shot("12-conditions")
        app.buttons["Checklist"].firstMatch.tap(); see("packed")
        XCTAssertEqual(element("packed").label, "0 of 18 packed")
        tap("tick-body"); tap("tick-lens"); app.swipeDown(); app.swipeDown()
        XCTAssertEqual(element("packed").label, "2 of 18 packed"); shot("13-checklist")
        go("Theory"); go("Field Guide")
    }

    func testTheory() {
        launch(); go("Theory"); tap("theory-exposure"); sleep(1); shot("14-theory")
        reveal("remember-exposure"); XCTAssertTrue(element("remember-exposure").exists)
    }

    func testRedLightAndSettings() {
        launch(); see("headline"); sleep(2); tap("night-vision"); sleep(2); shot("15-red-tonight")
        go("Gear"); sleep(1); shot("16-red-gear")
        tap("settings"); see("red-toggle"); sleep(1); shot("17-red-settings")
        tap("close-settings"); sleep(1); tap("night-vision"); sleep(1)
        tap("settings"); reveal("licence"); sleep(1); shot("18-settings")
        tap("licence"); XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'GNU GENERAL PUBLIC LICENSE'")).firstMatch.waitForExistence(timeout: 5))
    }
}
