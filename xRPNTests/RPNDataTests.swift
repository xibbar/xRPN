import XCTest
@testable import MyRPN

@MainActor
final class RPNDataTests: XCTestCase {
    // 先頭がX。入力欄と確定済みスタックは別々に検証する。
    private func check(_ keys: String, _ stack: [Decimal], input: String = "",
                       file: StaticString = #filePath, line: UInt = #line) {
        let data = RPNData()
        for key in keys.split(separator: " ") {
            switch key {
            case "ENTER": data.enter()
            case "+", "-", "*", "/": data.fourOperate(String(key))
            case "XY": data.xy_trade()
            case "DROP": data.drop()
            case "AC": data.allClear()
            case "DEL": data.deleteLeft()
            case "坪": data.tsubo()
            case "税": data.tax()
            case ".": data.dot()
            case "00": data.number("00")
            default:
                guard key.count == 1, key.first?.isNumber == true else {
                    XCTFail("Unknown key: \(key)", file: file, line: line)
                    return
                }
                data.number(String(key))
            }
        }
        XCTAssertEqual(data.stackNumbers, stack, keys, file: file, line: line)
        XCTAssertEqual(data.enterringString, input, keys, file: file, line: line)
    }

    func testEnterKeepsEntryUntilNextDigit() {
        check("5 ENTER", [5], input: "5")
        check("5 ENTER 3", [5], input: "3")
        check("5 ENTER *", [25])
        check("5 ENTER ENTER", [5, 5], input: "5")
    }

    func testEnterDuplicatesCalculatedResult() {
        check("2 ENTER 3 + ENTER", [5, 5])
        check("2 ENTER 3 + ENTER *", [25])
    }

    func testBinaryOperatorsWithEntry() {
        check("2 ENTER 3 +", [5])
        check("1 0 ENTER 3 -", [7])
        check("3 ENTER 1 0 -", [-7])
        check("3 ENTER 4 *", [12])
        check("1 2 ENTER 3 /", [4])
        check("3 ENTER 1 2 /", [Decimal(25) / 100])
    }

    func testBinaryOperatorsWithoutEntry() {
        check("2 ENTER 3 ENTER 4 * +", [14])
        check("2 ENTER 3 ENTER 4 + -", [-5])
        check("2 ENTER 3 ENTER 4 + *", [14])
        check("8 ENTER 2 ENTER 2 + /", [2])
    }

    func testDecimalArithmetic() {
        check("0 . 1 ENTER 0 . 2 +", [Decimal(3) / 10])
        check(". 5 ENTER . 2 *", [Decimal(1) / 10])
        check("1 ENTER 8 /", [Decimal(125) / 1000])
    }

    func testSwapPreservesDeeperStack() {
        check("1 ENTER 2 ENTER 3 XY", [2, 3, 1])
        check("1 ENTER 2 ENTER 3 XY XY", [3, 2, 1])
        check("1 ENTER 2 ENTER 3 XY -", [1, 1])
    }

    func testClearAndDelete() {
        check("1 2 3 DEL", [], input: "12")
        check("1 ENTER 2 DROP", [1])
        check("1 ENTER 2 DROP DROP", [])
        check("1 ENTER 2 AC", [])
        check("1 ENTER 2 AC 3", [], input: "3")
    }

    func testDecimalPointAndDoubleZero() {
        check(".", [], input: "0.")
        check("2 ENTER .", [2], input: "0.")
        check("1 00 . 00", [], input: "100.00")
        check("0 0 7", [], input: "7")
        check("0 00", [], input: "0")
        check("1 . 2 . 3", [], input: "1.23")
    }

    func testConstants() {
        check("坪", [], input: "3.305")
        check("税", [], input: "1.1")
        check("1 0 坪", [10], input: "3.305")
        check("1 0 坪 *", [Decimal(3305) / 100])
        check("1 00 税 *", [110])
        check("1 00 ENTER 税 *", [110])
        check("2 ENTER 坪 *", [Decimal(661) / 100])
    }

    func testInsufficientOperandsPreserveState() {
        check("+", [])
        check("5 /", [], input: "5")
        check("1 ENTER 2 + -", [3])
        check("DROP", [])
        check("DEL", [])
        check("AC", [])
    }

    func testEntryFormattingPreservesPrecision() {
        let data = RPNData()
        for digit in "1234567" { data.number(String(digit)) }
        XCTAssertEqual(data.enterringStringWithDelimiter(), "1,234,567")
        data.dot()
        XCTAssertEqual(data.enterringStringWithDelimiter(), "1,234,567.")
        data.number("00")
        XCTAssertEqual(data.enterringStringWithDelimiter(), "1,234,567.00")
    }
}
