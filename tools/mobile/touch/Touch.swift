// Real fingers for a game in the iPhone simulator. Only a test of Xcode can give them, so this is not Blood.
import XCTest

final class Touch: XCTestCase {
    var game = XCUIApplication(bundleIdentifier: "org.bloodbit.coins")
    let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    /// A place in the points of the window.
    func at(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        game.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }

    /// Buttons and menus stay so far away from the top and the bottom of a phone that stands.
    let notch: CGFloat = 60

    /// The menus lie around the middle.
    func tapMenu(_ right: CGFloat, _ down: CGFloat) {
        let size = game.frame.size
        at(size.width / 2 + right, size.height / 2 + down).tap()
        sleep(1)
    }

    /// Panels at the bottom stand on the line of the phone.
    func tapBelow(_ up: CGFloat) {
        let size = game.frame.size
        at(size.width / 2, size.height - notch - up).tap()
    }

    /// `away`: the game sleeps. Xcode says on a slow computer half a minute late that a game sleeps or wakes, so only the picture and the sound tell it.
    func keep(_ name: String, away: Bool = false) throws {
        let folder = try XCTUnwrap(ProcessInfo.processInfo.environment["PICTURES"])
        try XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(folder)/\(name).png"))
        if !away { XCTAssertNotEqual(game.state, .notRunning, name) }
    }

    /// Some pictures after each other, `name-1` to `name-8`, for what shows only a moment or comes late: a slow computer can stand still for half a minute. `run.sh` looks at all of them.
    func keepSome(_ name: String) throws {
        for number in 1...8 {
            try keep("\(name)-\(number)")
            sleep(2)
        }
    }

    func testFingersSleepAndSaves() throws {
        game.launch()
        sleep(6)
        try keep("touch-1-start")
        let size = game.frame.size
        let stick = at(86, size.height - notch - 114)
        stick.press(forDuration: 0.1, thenDragTo: stick.withOffset(CGVector(dx: 60, dy: 0)), withVelocity: .fast, thenHoldForDuration: 2)
        sleep(1)
        try keep("touch-2-moved")
        XCUIDevice.shared.press(.home)
        sleep(5)
        try keep("touch-2-home", away: true)
        game.activate()
        sleep(3)
        try keep("touch-3-woken")
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(3)
        try keep("touch-4-turned")
        XCUIDevice.shared.orientation = .portrait
        sleep(3)
        at(size.width - 38, notch + 38).tap()
        sleep(1)
        try keep("touch-5-paused")
        tapMenu(0, -1)
        try keep("touch-6-settings")
        tapMenu(57, 30)
        try keep("touch-7-german")
        tapMenu(0, 150)
        game.terminate()
        game.launch()
        sleep(6)
        try keep("touch-8-again")
    }

    /// A game that ends while it is awake asks for a report at its next start, and one that ends in its sleep does not. `run.sh` is the server.
    func testCrashReport() throws {
        game.launchEnvironment["BLOODBIT_REPORTS"] = "http://localhost:8734/"
        game.launch()
        sleep(6)
        let size = game.frame.size
        let stick = at(86, size.height - notch - 114)
        stick.press(forDuration: 0.1, thenDragTo: stick.withOffset(CGVector(dx: 60, dy: 0)), withVelocity: .fast, thenHoldForDuration: 1)
        game.terminate()
        game.launch()
        sleep(6)
        try keep("report-1-asked")
        tapMenu(0, 63)
        try keepSome("report-2-sent")
        XCUIDevice.shared.press(.home)
        sleep(5)
        game.terminate()
        game.launch()
        sleep(6)
        try keepSome("report-3-slept")
        game.terminate()
    }

    /// The field of paint opens the keyboard, which does not cover it, and the title takes the word.
    func testKeyboard() throws {
        game = XCUIApplication(bundleIdentifier: "org.bloodbit.paint")
        game.launch()
        sleep(6)
        tapBelow(227)
        let keyboard = game.keyboards.firstMatch
        XCTAssertTrue(keyboard.waitForExistence(timeout: 10), "the field opens no keyboard")
        let lesson = game.buttons["Continue"]
        if lesson.waitForExistence(timeout: 2) { lesson.tap() }
        for letter in ["m", "o", "o", "n"] { keyboard.keys.matching(NSPredicate(format: "label ==[c] %@", letter)).firstMatch.tap() }
        sleep(1)
        try keep("keyboard-1-typed")
        keyboard.buttons.matching(NSPredicate(format: "label ==[c] 'return' OR label ==[c] 'done'")).firstMatch.tap()
        XCTAssertTrue(keyboard.waitForNonExistence(timeout: 10), "the keyboard stays")
        sleep(1)
        try keep("keyboard-2-closed")
        game.terminate()
    }

    /// The share sheet, a page, a reminder and the window for a review.
    func testPocket() throws {
        game = XCUIApplication(bundleIdentifier: "org.bloodbit.pocket")
        game.launch()
        sleep(6)
        tapBelow(87)
        let sheet = game.otherElements["ActivityListView"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 15), "no share sheet")
        sleep(1)
        try keep("pocket-1-shared")
        sheet.swipeUp()
        let photos = game.descendants(matching: .any).matching(NSPredicate(format: "label == 'Save Image'")).firstMatch
        XCTAssertTrue(photos.waitForExistence(timeout: 5), "the picture cannot go to the photos")
        photos.tap()
        for word in ["Allow", "OK"] where system.buttons[word].waitForExistence(timeout: 5) { system.buttons[word].tap(); break }
        sleep(2)
        try keep("pocket-1-saved")
        let close = game.buttons.matching(NSPredicate(format: "label ==[c] 'close'")).firstMatch
        if close.exists { close.tap() } else if sheet.exists { at(game.frame.width / 2, notch + 20).tap() }
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 10), "the share sheet stays")
        tapBelow(48)
        let browser = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        XCTAssertTrue(browser.wait(for: .runningForeground, timeout: 20), "no page opens")
        sleep(12)
        try keep("pocket-2-page", away: true)
        game.activate()
        sleep(3)
        for _ in 0..<10 { tapBelow(126) }
        let allow = system.buttons["Allow"]
        XCTAssertTrue(allow.waitForExistence(timeout: 15), "nobody asks for the right to remind")
        allow.tap()
        // The chest rests a minute, but only while the player sees it.
        sleep(50)
        try keep("pocket-3-empty")
        XCUIDevice.shared.press(.home)
        let reminder = system.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'The chest is full'")).firstMatch
        XCTAssertTrue(reminder.waitForExistence(timeout: 30), "no reminder comes")
        try keep("pocket-4-reminded", away: true)
        // It is found before it has slid into the picture.
        usleep(1_500_000)
        if reminder.exists { try keep("pocket-4-reminded", away: true) }
        game.activate()
        sleep(20)
        for _ in 0..<10 { tapBelow(126) }
        sleep(10)
        try keep("pocket-5-review")
    }
}
