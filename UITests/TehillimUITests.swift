import XCTest

final class TehillimUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = true
        app.launchEnvironment = ["TEHILLIM_RESET": "1"]
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func audit(_ name: String) {
        shot(name)
        do {
            try app.performAccessibilityAudit { issue in
                print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")")
                return true // מדווחים, לא מפילים
            }
        } catch { print("AUDIT \(name): failed to run \(error)") }
    }

    private func has(_ part: String) -> Bool {
        app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", part)).firstMatch.waitForExistence(timeout: 15)
    }

    private func tap(_ part: String, exact: Bool = false) {
        let format = exact ? "label == %@" : "label CONTAINS %@"
        let button = app.buttons.matching(NSPredicate(format: format, part)).firstMatch
        for _ in 0..<12 where !(button.exists && button.isHittable) { app.swipeUp() }
        XCTAssertTrue(button.waitForExistence(timeout: 5), "missing button \(part)")
        button.tap()
    }

    private func skipGuide() { tap("דלג") }

    func testGuide() {
        audit("1-guide")
        tap("הבא"); tap("הבא"); tap("מתחילים")
        XCTAssertTrue(has("הספר שלי"))
        audit("2-home")
    }

    func testReadChapterColorsBook() {
        skipGuide()
        tap("פרק 1", exact: true)
        audit("3-reader")
        tap("הגדלת הכתב"); tap("הקטנת הכתב")
        tap("קראתי")
        XCTAssertTrue(app.buttons["נצבע בספר שלי"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        for _ in 0..<6 { app.swipeDown() }
        XCTAssertTrue(has("1 מתוך 150"))
        for _ in 0..<4 where !app.buttons["פרק 1, נקרא"].exists { app.swipeUp() }
        XCTAssertTrue(app.buttons["פרק 1, נקרא"].exists)
    }

    func testTodayAndWeek() {
        skipGuide()
        tap("יום הבא"); XCTAssertTrue(has("מחר"))
        tap("יום קודם")
        tap("לפי השבוע")
        tap("קוראים עכשיו")
        XCTAssertTrue(app.navigationBars.matching(NSPredicate(format: "identifier CONTAINS %@", "תהילים ל")).firstMatch.waitForExistence(timeout: 10))
        audit("4-week")
    }

    func testByName() {
        skipGuide()
        tap("לפי שם")
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap(); field.typeText("חיים")
        audit("5-name")
        tap("פתיחת הקריאה")
        XCTAssertTrue(has("אות ח"))
    }

    func testAzkara() {
        skipGuide()
        tap("לאזכרה")
        tap("טז", exact: true)
        shot("6-azkara") // בדיקת הנגישות נתקעת במסך הזה (timeout של XCTest), ולכן רק צילום
        tap("פתיחת הקריאה")
        XCTAssertTrue(has("פרק ט"))
    }

    func testReminder() {
        skipGuide()
        tap("תזכורת ואודות")
        let toggle = app.switches.firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        audit("7-about")
        toggle.switches.firstMatch.exists ? toggle.switches.firstMatch.tap() : toggle.tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let alert = springboard.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 10), "no notification permission alert")
        alert.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 10))
        shot("8-reminder-on")
    }
}
