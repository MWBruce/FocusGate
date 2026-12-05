import XCTest

final class FocusGateLaunchTests: XCTestCase {
    func testAppLaunchesWithTabsAndCanSwitchTabs() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Manage schedules"].waitForExistence(timeout: 10))

        app.tabBars.buttons["Sessions"].tap()
        XCTAssertTrue(app.staticTexts["Enabled schedules"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Weekday focus"].waitForExistence(timeout: 5))
        app.buttons["focusgate.schedule.add"].tap()
        XCTAssertTrue(app.textFields["focusgate.schedule.name"].waitForExistence(timeout: 5))
        app.buttons["Cancel"].tap()

        app.tabBars.buttons["Reports"].tap()
        XCTAssertTrue(app.staticTexts["Your reports will appear here."].waitForExistence(timeout: 5))

        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Your settings will appear here."].waitForExistence(timeout: 5))
    }
}
