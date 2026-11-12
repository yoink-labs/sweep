import XCTest

final class SweepUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    override func tearDownWithError() throws {
        XCUIApplication().terminate()
    }

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"] + arguments
        app.launch()
        return app
    }

    private func waitForLabel(_ element: XCUIElement, _ label: String, timeout: TimeInterval = 15) {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: timeout), .completed, "expected \(label)")
    }

    /// First run: three onboarding plates, decline, land on Sweep, visit
    /// every tab.
    func testOnboardingThenEveryTab() throws {
        let app = launch(["-reset-onboarding"])

        let continueButton = app.buttons["Continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 15))
        continueButton.tap()
        XCTAssertTrue(app.buttons["Continue"].waitForExistence(timeout: 5))
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.buttons["onboarding.notNow"].waitForExistence(timeout: 5))
        app.buttons["onboarding.notNow"].tap()

        XCTAssertTrue(app.staticTexts["home.headline"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["home.scanButton"].exists)

        app.buttons["Review"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Scan to start"].waitForExistence(timeout: 5))

        app.buttons["Settings"].firstMatch.tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "How Sweep handles")).firstMatch.waitForExistence(timeout: 5))
    }

    /// The main flow: scan, review the copies Sweep found, delete them, and
    /// see the measured number.
    func testScanReviewDeleteShowsTheMeasuredNumber() throws {
        let app = launch(["-skip-onboarding"])

        let orb = app.buttons["home.scanButton"]
        XCTAssertTrue(orb.waitForExistence(timeout: 15))
        waitForLabel(orb, "Scan")
        orb.tap()

        waitForLabel(orb, "Review", timeout: 20)
        XCTAssertTrue(app.buttons["findings.duplicates"].exists)
        app.buttons["findings.duplicates"].tap()

        let delete = app.buttons["review.delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: 10))
        waitForLabel(delete, "Delete 6")
        delete.tap()

        let bytes = app.descendants(matching: .any)["completion.bytes"]
        XCTAssertTrue(bytes.waitForExistence(timeout: 10))
        XCTAssertEqual(bytes.label, "25.2 MB")
        app.buttons["completion.done"].tap()

        XCTAssertTrue(app.staticTexts["All clear"].waitForExistence(timeout: 10))
    }

    /// One by one: mark two, undo one, and the list reflects exactly one.
    func testSwipeReviewMarksAndUndoes() throws {
        let app = launch(["-skip-onboarding", "-auto-scan", "-tab", "review", "-category", "screenshots"])

        let oneByOne = app.buttons["review.oneByOne"]
        XCTAssertTrue(oneByOne.waitForExistence(timeout: 20))
        oneByOne.tap()

        let deleteButton = app.buttons["swipe.delete"]
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 5))
        deleteButton.tap()
        deleteButton.tap()
        app.buttons["Undo"].tap()
        app.buttons["swipe.done"].tap()

        waitForLabel(app.buttons["review.delete"], "Delete 1", timeout: 5)
    }
}
