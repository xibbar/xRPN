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

// MARK: - 入力と表示の境界
extension RPNDataTests {
    func testGroupingBoundaries() {
        for (digits, expected) in [
            ("0", "0"), ("999", "999"), ("1000", "1,000"),
            ("999999", "999,999"), ("1000000", "1,000,000"),
            ("1000.00000001", "1,000.00000001"),
            ("9223372036854775807", "9,223,372,036,854,775,807")
        ] {
            let data = RPNData()
            for digit in digits {
                if digit == "." { data.dot() } else { data.number(String(digit)) }
            }
            XCTAssertEqual(data.enterringStringWithDelimiter(), expected, digits)
            XCTAssertEqual(data.enterringString, digits)
        }
    }

    func testCarryPastIntMaxInCalculation() {
        // 入力表示はIntに制限されるが、計算結果はDecimalで保持できる。
        let keys = String(Int.max).map(String.init).joined(separator: " ")
        check(keys + " ENTER 1 +", [Decimal(Int.max) + 1])
    }

    func testPrecisionBeyondSevenDisplayedPlaces() {
        let unit = Decimal(1) / 100_000_000
        check(". 00 00 00 0 1 ENTER 2 *", [unit * 2])
        check("1 ENTER . 00 00 00 0 1 -", [1 - unit])
        check("1 ENTER 3 /", [Decimal(1) / 3])
    }

    func testEditingAcrossDecimalPoint() {
        check(". DEL", [], input: "0")
        check(". DEL DEL", [])
        check("1 . 00 DEL DEL", [], input: "1.")
        check("1 . 00 DEL DEL DEL 2", [], input: "12")
        check("1 . 2 DEL . 3", [], input: "1.3")
        check("4 ENTER 5 DEL 6 +", [10])
    }

    func testZeroOperands() {
        check("0 ENTER 5 -", [-5])
        check("5 ENTER 0 *", [0])
        check("0 ENTER 4 /", [0])
        check("0 ENTER +", [0])
        check("3 ENTER 3 - ENTER 7 +", [7, 0])
    }

    func testDigitsAfterEnteringZero() {
        check("0 ENTER 1 2", [0], input: "12")
        check("0 ENTER 1 2 +", [12])
        check("0 ENTER 0 . 5", [0], input: "0.5")
        check("1 2 ENTER DEL 3", [12], input: "13")
    }

    func testLargeIntegerDisplayAndEntry() {
        let data = RPNData()
        for digit in "9223372036854775808" { data.number(String(digit)) }
        data.dot()
        data.number("00")
        XCTAssertEqual(data.enterringStringWithDelimiter(), "9,223,372,036,854,775,808.00")
        data.enter()
        XCTAssertEqual(data.stackNumbers, [Decimal(Int.max) + 1])
    }

    func testUnrepresentableInputIsPreserved() {
        for size in [40, 200] {
            let digits = String(repeating: "9", count: size)
            let data = RPNData(stack: [7])
            for digit in digits { data.number(String(digit)) }
            XCTAssertEqual(data.enterringStringWithDelimiter().filter { $0 != "," }, digits)
            data.enter()
            data.xy_trade()
            data.tax()
            data.fourOperate("+")
            XCTAssertFalse(data.commitEntry())
            XCTAssertEqual(data.stackNumbers, [7])
            XCTAssertEqual(data.enterringString, digits)
            XCTAssertFalse(data.newEnterring)
        }
    }
}

// MARK: - 異常操作と復帰
extension RPNDataTests {
    func testOperandAvailabilityAtStackBoundary() {
        let data = RPNData()
        XCTAssertFalse(data.fourOperatable())
        data.number("3")
        XCTAssertFalse(data.fourOperatable())
        data.enter()
        XCTAssertTrue(data.fourOperatable())
        data.drop()
        XCTAssertFalse(data.fourOperatable())
        data.enter()
        XCTAssertTrue(data.fourOperatable())
        data.fourOperate("-")
        XCTAssertFalse(data.fourOperatable())
        XCTAssertEqual(data.stackNumbers, [0])
    }

    func testRepeatedInvalidOperatorsDoNotConsumeInput() {
        check("+ - * /", [])
        check("9 + - * /", [], input: "9")
        check("9 + - * / ENTER 3 /", [3])
        check("7 ENTER 2 - * / + -", [5])
        check("7 ENTER 2 - * / + - 4 *", [20])
    }

    func testEmptyOperationsAndRecovery() {
        check("ENTER", [])
        check("ENTER ENTER DEL DROP AC AC 4 ENTER 2 /", [2])
        check("1 ENTER 2 + DEL DEL", [3])
        check("1 ENTER 2 + DROP DROP 7", [], input: "7")
        check("1 ENTER 2 + ENTER AC 8 ENTER 2 -", [6])
        check(". . . 5 . . 0", [], input: "0.50")
    }

    func testDivisionByZeroPreservesEntryForCorrection() {
        check("9 ENTER 7 ENTER 0 /", [7, 9], input: "0")
        check("0 ENTER 0 /", [0], input: "0")
        check("7 ENTER 0 / 2 /", [Decimal(35) / 10])
        check("7 ENTER 0 . 00 / AC 4 ENTER *", [16])
    }

    func testDivisionByZeroPreservesStackOperands() {
        check("9 ENTER 7 ENTER 2 ENTER 2 - /", [0, 7, 9])
        check("9 ENTER 7 ENTER 2 ENTER 2 - / DROP 7 /", [1, 9])
    }

    func testSwapWithoutEnoughOperands() {
        check("XY", [])
        check("AC XY", [])
        check("1 2 XY 3", [], input: "123")
        check("2 ENTER 3 + XY", [5])
    }

    func testOverflowAndUnderflowPreserveOperands() {
        for value in [Decimal.greatestFiniteMagnitude, Decimal.leastNonzeroMagnitude] {
            let data = RPNData(stack: [10, value, 7])
            data.fourOperate(value > 1 ? "*" : "/")
            XCTAssertEqual(data.stackNumbers, [10, value, 7])
        }
    }

    func testInvalidOperatorPreservesStack() {
        let data = RPNData(stack: [2, 3])
        data.fourOperate("?")
        XCTAssertEqual(data.stackNumbers, [2, 3])
    }

    func testClearResetsEnterMode() {
        let data = RPNData()
        data.number("5")
        data.enter()
        data.allClear()
        XCTAssertFalse(data.newEnterring)
        data.enter()
        XCTAssertFalse(data.newEnterring)
    }
}

// MARK: - 複数段の計算
extension RPNDataTests {
    func testNestedExpressionsAndOperandOrder() {
        check("2 ENTER 3 + 4 ENTER 5 + *", [45])
        check("1 0 ENTER 2 - 3 ENTER 1 + /", [2])
        check("9 ENTER 8 ENTER 2 / 3 ENTER 5 - * +", [1])
        check("7 ENTER 2 ENTER 3 ENTER 4 ENTER 5 + * -", [-25, 7])
        check("5 ENTER 8 - 2 * 4 /", [Decimal(-15) / 10])
    }

    func testRepeatedEnterAndResultReuse() {
        check("3 ENTER ENTER ENTER", [3, 3, 3], input: "3")
        check("3 ENTER ENTER ENTER + + +", [12])
        check("2 ENTER * ENTER * ENTER *", [256])
        check("6 ENTER 2 / ENTER ENTER * +", [12])
    }

    func testSwapDropAndContinue() {
        check("7 ENTER 8 ENTER 3 XY -", [-5, 7])
        check("7 ENTER 8 ENTER 3 XY - XY /", [Decimal(-5) / 7])
        check("1 ENTER 2 ENTER 3 ENTER 4 XY DROP +", [6, 1])
        check("1 ENTER 2 ENTER 3 XY DROP DROP DROP", [])
    }

    func testConstantsInChainedExpressions() {
        check("1 00 税 * 税 /", [100])
        check("2 0 坪 * 税 *", [Decimal(7271) / 100])
        check("税 坪", [Decimal(11) / 10], input: "3.305")
        check("1 00 ENTER 税 * 5 0 税 * +", [165])
        check("2 ENTER 3 + 坪 *", [Decimal(16525) / 1000])
    }

    func testDeepStackMaintainsLIFOOrder() {
        let data = RPNData()
        for n in 1...100 {
            for digit in String(n) { data.number(String(digit)) }
            data.enter()
        }
        data.drop() // ENTER直後に残る入力欄だけを消す
        XCTAssertEqual(data.stackNumbers, (1...100).reversed().map { Decimal($0) })
        for _ in 1..<100 { data.fourOperate("+") }
        XCTAssertEqual(data.stackNumbers, [5050])
        XCTAssertTrue(data.enterringString.isEmpty)
    }
}

// UIや触覚フィードバックを介さず、状態遷移を直接検証する。
final class RPNEngineTests: XCTestCase {
    func testEnterAndReuseResult() throws {
        var engine = RPNEngine()
        try engine.apply(.digits("5"))
        try engine.apply(.enter)
        XCTAssertTrue(engine.replaceOnDigit)
        try engine.apply(.calculate(.multiply))
        XCTAssertEqual(engine.stack, [25])
        XCTAssertEqual(engine.entry, "")
        XCTAssertFalse(engine.replaceOnDigit)
        try engine.apply(.enter)
        try engine.apply(.calculate(.subtract))
        XCTAssertEqual(engine.stack, [0])
    }

    func testDivisionFailureDoesNotChangeState() throws {
        var engine = RPNEngine(stack: [8])
        try engine.apply(.digits("0"))
        let original = engine
        XCTAssertThrowsError(try engine.apply(.calculate(.divide))) {
            XCTAssertEqual($0 as? RPNEngine.Failure, .divisionByZero)
        }
        XCTAssertEqual(engine, original)
        try engine.apply(.digits("2"))
        try engine.apply(.calculate(.divide))
        XCTAssertEqual(engine.stack, [4])
    }

    func testMoveAndRemoveUsingOriginalOffsets() throws {
        var engine = RPNEngine(stack: [1, 2, 3, 4, 5])
        try engine.apply(.digits("9"))
        try engine.apply(.move(IndexSet([0, 2]), to: 5))
        XCTAssertEqual(engine.stack, [2, 4, 5, 1, 3])
        try engine.apply(.move(IndexSet(integer: 4), to: 0))
        XCTAssertEqual(engine.stack, [3, 2, 4, 5, 1])
        try engine.apply(.remove(IndexSet([1, 3])))
        XCTAssertEqual(engine.stack, [3, 4, 1])
        XCTAssertEqual(engine.entry, "9")
    }

    func testInvalidActionsLeaveStateIntact() {
        var engine = RPNEngine(stack: [1])
        let original = engine
        let actions: [RPNEngine.Action] = [
            .remove(IndexSet([0, 1])), .move(IndexSet(integer: 0), to: 2),
            .move(IndexSet(integer: 1), to: 0), .digits("1x"), .swap, .calculate(.add)
        ]
        for action in actions {
            XCTAssertThrowsError(try engine.apply(action))
            XCTAssertEqual(engine, original)
        }
    }

    func testCommitAndReuseEntry() throws {
        var engine = RPNEngine()
        try engine.apply(.tax)
        try engine.apply(.commit)
        try engine.apply(.commit)
        XCTAssertEqual(engine.stack, [Decimal(11) / 10])
        XCTAssertEqual(engine.entry, "")
    }
}
