import XCTest

final class FocusGateLaunchTests: XCTestCase {
    func testAppLaunchesAsBlankScreen() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertEqual(app.buttons.count, 0)
        XCTAssertEqual(app.staticTexts.count, 0)
    }
}
