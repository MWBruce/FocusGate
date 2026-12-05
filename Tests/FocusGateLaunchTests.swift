import XCTest

final class FocusGateLaunchTests: XCTestCase {
    func testAppLaunchesWithTabsAndCanSwitchTabs() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Your focus plans will appear here."].waitForExistence(timeout: 5))

        app.tabBars.buttons["Sessions"].tap()
        XCTAssertTrue(app.buttons["Add schedule"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Weekday focus"].waitForExistence(timeout: 5))

        app.tabBars.buttons["Reports"].tap()
        XCTAssertTrue(app.staticTexts["Your reports will appear here."].waitForExistence(timeout: 5))

        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Your settings will appear here."].waitForExistence(timeout: 5))
    }
}
