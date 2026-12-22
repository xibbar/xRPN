import XCTest
import UIKit

final class CalculatorUITests: XCTestCase {
    @MainActor
    private func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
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
                        file: StaticString = #filePath, line: UInt = #line) {
        let field = app.staticTexts[id]
        XCTAssertTrue(field.wait(for: \.label, toEqual: value, timeout: 3),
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
            press(app, "clear", "8", "enter", "6")
            expect(app, "stack.top", "8")
            expect(app, "entry", "6")
            let window = app.windows.firstMatch.frame
            XCTAssertEqual(window.width > window.height, orientation.isLandscape)
            let keys = app.buttons.allElementsBoundByIndex.filter {
                $0.identifier.hasPrefix("key.")
            }
            XCTAssertEqual(keys.count, 25)
            for element in keys + [app.staticTexts["entry"], app.staticTexts["stack.top"]] {
                XCTAssertTrue(window.contains(element.frame), "\(element.identifier) outside \(window)")
                XCTAssertTrue(element.isHittable, element.identifier)
            }
            XCTAssertLessThanOrEqual(app.staticTexts["stack.top"].frame.maxY, app.staticTexts["entry"].frame.minY)
            press(app, "-")
            expect(app, "stack.top", "2")
        }
    }
}
