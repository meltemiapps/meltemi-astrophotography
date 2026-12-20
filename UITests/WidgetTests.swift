// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import XCTest

/// Looks at the widgets in the system's own gallery and at the Live Activity, and keeps pictures of them.
@MainActor
final class WidgetTests: XCTestCase {
    private let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }
    private func launch() -> XCUIApplication {
        let app = XCUIApplication(); app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_GB"]; app.launch()
        XCTAssertTrue(app.staticTexts["headline"].waitForExistence(timeout: 20))
        return app
    }

    func testWidgetsInTheGallery() throws {
        try XCTSkipIf(UIDevice.current.userInterfaceIdiom == .pad, "The iPad gallery is laid out differently; the widgets are the same.")
        continueAfterFailure = false
        _ = launch()
        XCUIDevice.shared.press(.home); sleep(2)
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.66)).press(forDuration: 2)
        let edit = home.buttons["Edit"].firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: 10)); edit.tap()
        home.buttons["Add Widget"].firstMatch.tap()
        let search = home.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 15)); search.tap(); search.typeText("SKY at"); sleep(3)
        let row = home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Meltemi Astro'")).allElementsBoundByIndex.last { $0.isHittable }
        XCTAssertNotNil(row); row?.tap(); sleep(6)
        for i in 0..<3 { shot("widget-\(i)"); home.swipeLeft(); sleep(3) }
    }

    func testLiveActivity() throws {
        try XCTSkipIf(UIDevice.current.userInterfaceIdiom == .pad, "Checked on iPhone, which also has the Dynamic Island.")
        let app = launch()
        let start = app.buttons["start-activity"]
        for _ in 0..<12 where !(start.exists && start.isHittable) { app.swipeUp(velocity: 900) }
        start.tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 5)); shot("activity-message")
        app.alerts.buttons["OK"].tap()
        XCUIDevice.shared.press(.home); sleep(3); shot("activity-island")
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.0)).press(forDuration: 0.1, thenDragTo: home.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.9)))
        sleep(3); shot("activity-lock-screen")
    }
}
