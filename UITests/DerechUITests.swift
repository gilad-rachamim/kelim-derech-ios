import XCTest

final class DerechUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() { continueAfterFailure = true }

    private func launch(guideSeen: Bool = true) {
        app.launchEnvironment = ["UITEST_RESET": "1"]
        app.launchArguments = guideSeen ? ["-seenGuide", "YES"] : []
        app.launch()
    }

    private func audit(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
        do {
            try app.performAccessibilityAudit { issue in
                print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")")
                return true
            }
        } catch { print("AUDIT \(name): failed to run \(error)") }
    }

    private func tap(_ identifier: String) {
        let button = app.buttons[identifier].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 15), "missing button \(identifier)")
        for _ in 0..<5 where !button.isHittable { app.swipeUp() }
        button.tap()
    }

    func testGuideShowsAndSkips() {
        launch(guideSeen: false)
        XCTAssertTrue(app.buttons["דלג"].waitForExistence(timeout: 20))
        audit("0-guide")
        tap("לתחנה הבאה")
        tap("לתחנה הבאה")
        audit("0-guide-last")
        tap("מתחילים")
        XCTAssertTrue(app.buttons["depart"].waitForExistence(timeout: 10))
        tap("איך זה עובד")
        tap("דלג")
        XCTAssertTrue(app.buttons["depart"].waitForExistence(timeout: 10))
    }

    func testDepartOpensPrayerAndReads() {
        launch()
        XCTAssertTrue(app.buttons["depart"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["depart"].isHittable)
        audit("1-home")
        tap("depart")
        XCTAssertTrue(app.staticTexts["נוסח אשכנז"].waitForExistence(timeout: 10))
        audit("2-prayer-ashkenaz")
        tap("read")
        _ = app.buttons["עצירה"].waitForExistence(timeout: 5)
        audit("3-reading")
        tap("סגור")
    }

    func testOtherNuschaotAndReturnPhrase() {
        launch()
        tap("עדות המזרח")
        let toggle = app.switches["returning"].firstMatch
        for _ in 0..<5 where !toggle.isHittable { app.swipeUp() }
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.5)).tap()
        audit("4-home-edot")
        for _ in 0..<3 { app.swipeDown() }
        tap("depart")
        XCTAssertTrue(app.staticTexts["נוסח עדות המזרח"].waitForExistence(timeout: 10))
        audit("5-prayer-edot-return")
        tap("פסוקים לשמירה")
        app.swipeUp()
        audit("6-extras")
        tap("סגור")
        for _ in 0..<3 { app.swipeUp() }
        tap("ספרד")
        for _ in 0..<3 { app.swipeDown() }
        tap("depart")
        XCTAssertTrue(app.staticTexts["נוסח ספרד"].waitForExistence(timeout: 10))
        audit("7-prayer-sefard")
    }

    func testCompassAsksOnlyWhenPressed() {
        app.resetAuthorizationStatus(for: .location)
        launch()
        XCTAssertTrue(app.buttons["compass"].waitForExistence(timeout: 20))
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        XCTAssertEqual(system.alerts.count, 0)
        tap("compass")
        XCTAssertTrue(app.buttons["הפעלת המצפן"].waitForExistence(timeout: 10))
        audit("8-compass-before")
        XCTAssertEqual(system.alerts.count, 0)
        tap("הפעלת המצפן")
        let alert = system.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "9-permission"
        shot.lifetime = .keepAlways
        add(shot)
        // the middle button of the three: allow while using the app
        alert.buttons.element(boundBy: 1).tap()
        sleep(3)
        audit("10-compass-allowed")
        tap("סגור")
    }
}
