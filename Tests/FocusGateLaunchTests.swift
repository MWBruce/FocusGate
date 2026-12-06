import XCTest

final class FocusGateLaunchTests: XCTestCase {
    func testAppLaunchesWithTabsAndCanSwitchTabs() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertEqual(app.state, .runningForeground)
        if app.buttons["Skip"].waitForExistence(timeout: 3) {
            app.buttons["Skip"].tap()
        }
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 5))
        let homeCreateButton = app.buttons["focusgate.dashboard.create"]
        XCTAssertTrue(homeCreateButton.waitForExistence(timeout: 5))
        homeCreateButton.tap()
        XCTAssertTrue(app.textFields["focusgate.schedule.name"].waitForExistence(timeout: 5))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Manage schedules"].waitForExistence(timeout: 10))

        app.tabBars.buttons["Sessions"].tap()
        XCTAssertTrue(app.staticTexts["Enabled schedules"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Weekday focus"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Create session"].exists)
        XCTAssertEqual(app.switches.count, 0)
        XCTAssertFalse(app.buttons["Start session"].exists)
        XCTAssertFalse(app.buttons["End session"].exists)
        app.buttons["focusgate.schedule.add"].tap()
        XCTAssertTrue(app.textFields["focusgate.schedule.name"].waitForExistence(timeout: 5))
        app.buttons["Cancel"].tap()

        app.tabBars.buttons["Reports"].tap()
        XCTAssertTrue(app.navigationBars["Screen Time"].waitForExistence(timeout: 5))
        if app.staticTexts["Screen Time access needed"].exists {
            XCTAssertTrue(app.buttons["Request Screen Time access"].exists)
        }

        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Permissions"].waitForExistence(timeout: 5))
        let eventCount = app.staticTexts["focusgate.metrics.eventCount"]
        XCTAssertTrue(eventCount.waitForExistence(timeout: 5))
        XCTAssertGreaterThan(Int(eventCount.label.split(separator: " ").first ?? "") ?? 0, 0)
        XCTAssertTrue(app.buttons["Personalise"].exists)
    }
}
