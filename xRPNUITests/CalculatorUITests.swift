import XCTest
import UIKit

final class CalculatorUITests: XCTestCase {
    @MainActor
    private func launch(language: String = "ja") -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-xRPN-UI-Test", "-xRPN-Reset", "-AppleLanguages", "(\(language))"]
        app.launch()
        return app
    }

    @MainActor
    private func press(_ app: XCUIApplication, _ keys: String...) {
        for key in keys {
            app.buttons["key." + key].tap()
        }
    }

    @MainActor
    private func expect(_ app: XCUIApplication, _ id: String, _ value: String,
                        timeout: TimeInterval = 3, file: StaticString = #filePath, line: UInt = #line) {
        let field = app.staticTexts[id]
        XCTAssertTrue(field.wait(for: \.label, toEqual: value, timeout: timeout),
                      "Expected \(id) to show \(value)", file: file, line: line)
    }

    @MainActor
    func testChainedCalculationAndClear() {
        let app = launch()
        press(app, "2", "enter", "3", "enter", "4", "×")
        expect(app, "stack.top", "12")
        press(app, "+")
        expect(app, "stack.top", "14")
        press(app, "clear")
        expect(app, "entry", "0")
        XCTAssertFalse(app.staticTexts["stack.top"].exists)
    }

    @MainActor
    func testCorrectZeroDivisor() {
        let app = launch()
        press(app, "7", "enter", "0", "÷")
        expect(app, "stack.top", "7")
        expect(app, "entry", "0")
        press(app, "2", "÷")
        expect(app, "stack.top", "3.5")
    }

    @MainActor
    func testBackspaceAndSubtractionOrder() {
        let app = launch()
        press(app, "1", "0", "enter", "3", "9", "backspace")
        expect(app, "entry", "3")
        press(app, "-")
        expect(app, "stack.top", "7")
    }

    @MainActor
    func testKeyboardAndStackFitWindow() {
        let app = launch()
        let device = XCUIDevice.shared
        let original = device.orientation.isValidInterfaceOrientation ? device.orientation : .portrait
        defer { device.orientation = original }
        let orientations: [UIDeviceOrientation] = UIDevice.current.userInterfaceIdiom == .pad
            ? [.portrait, .landscapeLeft] : [.portrait]
        for orientation in orientations {
            device.orientation = orientation
            let clear = app.buttons["key.clear"]
            XCTAssertTrue(clear.wait(for: \.isHittable, toEqual: true, timeout: 8))
            press(app, "clear", "8", "enter", "6")
            expect(app, "stack.top", "8")
            expect(app, "entry", "6")
            let window = app.windows.firstMatch.frame
            XCTAssertEqual(window.width > window.height, orientation.isLandscape)
            let keys = app.buttons.allElementsBoundByIndex.filter {
                $0.identifier.hasPrefix("key.")
            }
            XCTAssertEqual(keys.count, 25)
            let undo = app.buttons["key.undo"].frame
            let sign = app.buttons["key.sign"].frame
            let swap = app.buttons["key.swap"].frame
            XCTAssertEqual(undo.width, undo.height, accuracy: 1)
            XCTAssertEqual(sign.midX, swap.midX, accuracy: 1)
            XCTAssertEqual(sign.height, swap.height, accuracy: 1)
            XCTAssertLessThan(sign.maxY, swap.minY)
            XCTAssertEqual(swap.maxY - sign.minY, undo.height, accuracy: 1)
            for element in keys + [app.staticTexts["entry"], app.staticTexts["stack.top"]] {
                XCTAssertTrue(window.contains(element.frame), "\(element.identifier) outside \(window)")
                XCTAssertTrue(element.isHittable, element.identifier)
            }
            XCTAssertLessThanOrEqual(app.staticTexts["stack.top"].frame.maxY, app.staticTexts["entry"].frame.minY)
            if UIDevice.current.userInterfaceIdiom == .pad {
                let entry = app.staticTexts["entry"].frame
                let seven = app.buttons["key.7"].frame
                if window.width >= 760 && orientation.isLandscape {
                    XCTAssertLessThan(entry.maxX, undo.minX)
                } else {
                    XCTAssertLessThanOrEqual(entry.maxY, seven.minY)
                }
                if window.width >= 760 && window.height >= 700 {
                    XCTAssertGreaterThan(seven.width, 65)
                }
            }
            press(app, "-")
            expect(app, "stack.top", "2")
        }
    }

    @MainActor
    func testJapaneseDeleteButton() {
        let app = launch()
        press(app, "8", "enter", "3")
        let top = app.staticTexts["stack.top"]
        let start = top.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
        let end = start.withOffset(CGVector(dx: -90, dy: 0))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
        let delete = app.buttons["削除"]
        XCTAssertTrue(delete.waitForExistence(timeout: 3))
        delete.tap()
        XCTAssertTrue(top.waitForNonExistence(timeout: 3))
        expect(app, "entry", "3")
    }

    @MainActor
    func testDirectStackGesturesPreserveEntry() {
        let app = launch()
        press(app, "8", "enter", "3", "enter", "5")
        expect(app, "stack.top", "3")
        let top = app.staticTexts["stack.top"]
        let above = app.staticTexts["stack.row"]
        top.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5))
            .press(forDuration: 1.5, thenDragTo: above.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.25)),
                   withVelocity: .slow, thenHoldForDuration: 1.5)
        expect(app, "stack.top", "8", timeout: 5)
        expect(app, "entry", "5")
        let right = top.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5))
        let left = top.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5))
        right.press(forDuration: 0.05, thenDragTo: left, withVelocity: .fast, thenHoldForDuration: 0)
        expect(app, "stack.top", "3")
        XCTAssertFalse(above.exists)
        expect(app, "entry", "5")
        press(app, "+")
        expect(app, "stack.top", "8")
    }

    @MainActor
    func testSignUndoHistoryAndSettings() {
        let app = launch()
        press(app, "8", "enter", "2", "sign", "+")
        expect(app, "stack.top", "6")
        press(app, "undo")
        expect(app, "entry", "-2")
        XCTAssertFalse(app.buttons["key.undo"].isEnabled)
        press(app, "+", "clear")
        app.buttons["history"].tap()
        app.buttons["history.result"].firstMatch.tap()
        expect(app, "stack.top", "6")
        app.buttons["settings"].tap()
        XCTAssertTrue(app.textFields["taxPercent"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.textFields["tsuboFactor"].exists)
        app.buttons["キャンセル"].tap()
        expect(app, "stack.top", "6")
    }

    @MainActor
    func testFactorKeyLabelsAndInput() {
        let app = launch()
        for (key, title) in [("tsubo", "坪"), ("tax", "税")] {
            XCTAssertEqual(app.buttons["key." + key].label, title)
            press(app, "clear", key)
            XCTAssertNotEqual(app.staticTexts["entry"].label, "0")
        }
    }

    @MainActor
    func testTapToCopyPreservesInputAndUndo() {
        let app = launch()
        press(app, "8", "enter", "3", "enter", "5")
        for id in ["stack.row", "stack.top", "entry"] {
            app.staticTexts[id].tap()
            let notice = app.staticTexts["copy.notice"]
            XCTAssertTrue(notice.waitForExistence(timeout: 2))
            XCTAssertTrue(notice.waitForNonExistence(timeout: 4))
        }
        expect(app, "entry", "5")
        expect(app, "stack.top", "3")
        press(app, "undo")
        expect(app, "entry", "3")
        press(app, "2", "+")
        expect(app, "stack.top", "5")
    }

    @MainActor
    func testRestartHelpAndClearHistory() {
        let app = launch()
        press(app, "8", "enter", "2", "+", "5", ".")
        app.terminate()
        app.launchArguments = ["-xRPN-UI-Test", "-AppleLanguages", "(ja)"]
        app.launch()
        expect(app, "stack.top", "10")
        expect(app, "entry", "5.")
        app.buttons["help"].tap()
        XCTAssertTrue(app.staticTexts["使い方"].waitForExistence(timeout: 3))
        app.buttons["閉じる"].tap()
        app.buttons["history"].tap()
        app.buttons["全削除"].tap()
        app.buttons["すべて削除"].tap()
        XCTAssertTrue(app.staticTexts["まだ計算履歴がありません"].waitForExistence(timeout: 3))
        app.buttons["閉じる"].tap()
        expect(app, "entry", "5.")
    }

    @MainActor
    func testEnglishInterface() {
        let app = launch(language: "en")
        XCTAssertEqual(app.buttons["key.tsubo"].label, "Tsubo")
        XCTAssertEqual(app.buttons["key.tax"].label, "Tax")
        app.buttons["help"].tap()
        XCTAssertTrue(app.staticTexts["How to Use"].waitForExistence(timeout: 5))
        app.buttons["Close"].tap()
        app.buttons["history"].tap()
        XCTAssertTrue(app.staticTexts["No calculations yet"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testPrivacyPolicyInSettings() {
        for (language, title, excerpt) in [
            ("ja", "プライバシーポリシー", "開発者はアプリを通じて"),
            ("en", "Privacy Policy", "No account is required")
        ] {
            let app = launch(language: language)
            app.buttons["settings"].tap()
            let policy = app.buttons[title]
            XCTAssertTrue(policy.waitForExistence(timeout: 5))
            if !policy.isHittable { app.swipeUp() }
            policy.tap()
            let body = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", excerpt)).firstMatch
            XCTAssertTrue(body.waitForExistence(timeout: 5))
        }
    }
}
