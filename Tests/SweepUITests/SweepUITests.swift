import XCTest

final class SweepUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    override func tearDownWithError() throws {
        XCUIApplication().terminate()
    }

    /// The core first-run path: three onboarding plates, decline the system
    /// prompt, land on the survey, and reach every tab.
    func testOnboardingThenEveryTab() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-onboarding"]
        app.launch()

        let continueButton = app.buttons["Continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Your phone,\nwith room to breathe."].exists)
        continueButton.tap()

        XCTAssertTrue(app.staticTexts["Every photo compared.\nOn this iPhone."].waitForExistence(timeout: 5))
        app.buttons["Continue"].tap()

        XCTAssertTrue(app.buttons["onboarding.notNow"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["You keep\nthe last word."].exists)
        app.buttons["onboarding.notNow"].tap()

        XCTAssertTrue(app.staticTexts["home.headline"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["home.scanButton"].exists)

        app.buttons["Clean"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["What is on this iPhone."].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Photos. 320")).firstMatch.waitForExistence(timeout: 5))

        app.buttons["Settings"].firstMatch.tap()
        XCTAssertTrue(
            app.buttons
                .matching(NSPredicate(format: "label CONTAINS %@", "How Sweep handles"))
                .firstMatch
                .waitForExistence(timeout: 5)
        )
    }

    /// A returning user goes straight to the survey, and the primary action
    /// takes them into the inventory.
    func testReturningUserReachesTheSurvey() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-skip-onboarding"]
        app.launch()

        XCTAssertTrue(app.staticTexts["home.headline"].waitForExistence(timeout: 15))

        let open = app.buttons["home.scanButton"]
        XCTAssertTrue(open.waitForExistence(timeout: 15))

        // The library reading arrives asynchronously; the primary action only
        // becomes "Open the survey" once access is known.
        let opened = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label == %@", "Open the survey"),
            object: open
        )
        XCTAssertEqual(XCTWaiter.wait(for: [opened], timeout: 10), .completed)
        open.tap()

        XCTAssertTrue(app.staticTexts["What is on this iPhone."].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Full access"].exists)
    }
}
