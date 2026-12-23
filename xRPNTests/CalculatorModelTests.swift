import SwiftUI
import XCTest
@testable import xRPN

@MainActor
final class CalculatorModelTests: XCTestCase {
    // 先頭がX。入力欄と確定済みスタックは別々に検証する。
    private func check(_ keys: String, _ stack: [Decimal], input: String = "",
                       file: StaticString = #filePath, line: UInt = #line) {
        let calculator = CalculatorModel()
        for key in keys.split(separator: " ") {
            switch key {
            case "ENTER": calculator.enter()
            case "+", "-", "*", "/": calculator.calculate(String(key))
            case "XY": calculator.swapXY()
            case "DROP": calculator.drop()
            case "AC": calculator.clearAll()
            case "DEL": calculator.deleteLastCharacter()
            case "坪": calculator.insertTsuboFactor()
            case "税": calculator.insertTaxFactor()
            case ".": calculator.inputDecimalPoint()
            case "00": calculator.inputDigits("00")
            default:
                guard key.count == 1, key.first?.isNumber == true else {
                    XCTFail("Unknown key: \(key)", file: file, line: line)
                    return
                }
                calculator.inputDigits(String(key))
            }
        }
        XCTAssertEqual(calculator.stack, stack, keys, file: file, line: line)
        XCTAssertEqual(calculator.entry, input, keys, file: file, line: line)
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
        let calculator = CalculatorModel()
        for digit in "1234567" { calculator.inputDigits(String(digit)) }
        XCTAssertEqual(calculator.formattedEntry, "1,234,567")
        calculator.inputDecimalPoint()
        XCTAssertEqual(calculator.formattedEntry, "1,234,567.")
        calculator.inputDigits("00")
        XCTAssertEqual(calculator.formattedEntry, "1,234,567.00")
    }
}

// MARK: - 入力と表示の境界
extension CalculatorModelTests {
    func testGroupingBoundaries() {
        for (digits, expected) in [
            ("0", "0"), ("999", "999"), ("1000", "1,000"),
            ("999999", "999,999"), ("1000000", "1,000,000"),
            ("1000.00000001", "1,000.00000001"),
            ("9223372036854775807", "9,223,372,036,854,775,807")
        ] {
            let calculator = CalculatorModel()
            for digit in digits {
                if digit == "." { calculator.inputDecimalPoint() } else { calculator.inputDigits(String(digit)) }
            }
            XCTAssertEqual(calculator.formattedEntry, expected, digits)
            XCTAssertEqual(calculator.entry, digits)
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
        let calculator = CalculatorModel()
        for digit in "9223372036854775808" { calculator.inputDigits(String(digit)) }
        calculator.inputDecimalPoint()
        calculator.inputDigits("00")
        XCTAssertEqual(calculator.formattedEntry, "9,223,372,036,854,775,808.00")
        calculator.enter()
        XCTAssertEqual(calculator.stack, [Decimal(Int.max) + 1])
    }

    func testUnrepresentableInputIsPreserved() {
        for size in [40, 200] {
            let digits = String(repeating: "9", count: size)
            let calculator = CalculatorModel(stack: [7])
            for digit in digits { calculator.inputDigits(String(digit)) }
            XCTAssertEqual(calculator.formattedEntry.filter { $0 != "," }, digits)
            calculator.enter()
            calculator.swapXY()
            calculator.insertTaxFactor()
            calculator.calculate("+")
            XCTAssertFalse(calculator.commitEntry())
            XCTAssertEqual(calculator.stack, [7])
            XCTAssertEqual(calculator.entry, digits)
            XCTAssertFalse(calculator.shouldReplaceEntry)
        }
    }
}

// MARK: - 異常操作と復帰
extension CalculatorModelTests {
    func testOperandAvailabilityAtStackBoundary() {
        let calculator = CalculatorModel()
        XCTAssertFalse(calculator.canCalculate)
        calculator.inputDigits("3")
        XCTAssertFalse(calculator.canCalculate)
        calculator.enter()
        XCTAssertTrue(calculator.canCalculate)
        calculator.drop()
        XCTAssertFalse(calculator.canCalculate)
        calculator.enter()
        XCTAssertTrue(calculator.canCalculate)
        calculator.calculate("-")
        XCTAssertFalse(calculator.canCalculate)
        XCTAssertEqual(calculator.stack, [0])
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
            let calculator = CalculatorModel(stack: [10, value, 7])
            calculator.calculate(value > 1 ? "*" : "/")
            XCTAssertEqual(calculator.stack, [10, value, 7])
        }
    }

    func testInvalidOperatorPreservesStack() {
        let calculator = CalculatorModel(stack: [2, 3])
        calculator.calculate("?")
        XCTAssertEqual(calculator.stack, [2, 3])
    }

    func testClearResetsEnterMode() {
        let calculator = CalculatorModel()
        calculator.inputDigits("5")
        calculator.enter()
        calculator.clearAll()
        XCTAssertFalse(calculator.shouldReplaceEntry)
        calculator.enter()
        XCTAssertFalse(calculator.shouldReplaceEntry)
    }
}

// MARK: - 複数段の計算
extension CalculatorModelTests {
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
        let calculator = CalculatorModel()
        for n in 1...100 {
            for digit in String(n) { calculator.inputDigits(String(digit)) }
            calculator.enter()
        }
        calculator.drop() // ENTER直後に残る入力欄だけを消す
        XCTAssertEqual(calculator.stack, (1...100).reversed().map { Decimal($0) })
        for _ in 1..<100 { calculator.calculate("+") }
        XCTAssertEqual(calculator.stack, [5050])
        XCTAssertTrue(calculator.entry.isEmpty)
    }
}

// UIや触覚フィードバックを介さず、状態遷移を直接検証する。
final class RPNEngineTests: XCTestCase {
    func testEnterAndReuseResult() throws {
        var engine = RPNEngine()
        try engine.apply(.inputDigits("5"))
        try engine.apply(.enter)
        XCTAssertTrue(engine.shouldReplaceEntry)
        try engine.apply(.calculate(.multiply))
        XCTAssertEqual(engine.stack, [25])
        XCTAssertEqual(engine.entry, "")
        XCTAssertFalse(engine.shouldReplaceEntry)
        try engine.apply(.enter)
        try engine.apply(.calculate(.subtract))
        XCTAssertEqual(engine.stack, [0])
    }

    func testDivisionFailureDoesNotChangeState() throws {
        var engine = RPNEngine(stack: [8])
        try engine.apply(.inputDigits("0"))
        let original = engine
        XCTAssertThrowsError(try engine.apply(.calculate(.divide))) {
            XCTAssertEqual($0 as? RPNEngine.Failure, .divisionByZero)
        }
        XCTAssertEqual(engine, original)
        try engine.apply(.inputDigits("2"))
        try engine.apply(.calculate(.divide))
        XCTAssertEqual(engine.stack, [4])
    }

    func testMoveAndRemoveUsingOriginalOffsets() throws {
        var engine = RPNEngine(stack: [1, 2, 3, 4, 5])
        try engine.apply(.inputDigits("9"))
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
            .move(IndexSet(integer: 1), to: 0), .inputDigits("1x"), .swapXY, .calculate(.add)
        ]
        for action in actions {
            XCTAssertThrowsError(try engine.apply(action))
            XCTAssertEqual(engine, original)
        }
    }

    func testCommitAndReuseEntry() throws {
        var engine = RPNEngine()
        try engine.apply(.insertTaxFactor)
        try engine.apply(.commitEntry)
        try engine.apply(.commitEntry)
        XCTAssertEqual(engine.stack, [Decimal(11) / 10])
        XCTAssertEqual(engine.entry, "")
    }
}

@MainActor
final class StackDisplayTests: XCTestCase {
    func testNewestAtBottomAndEntrySeparate() {
        let model = CalculatorModel(stack: [3, 2, 1])
        model.inputDigits("4")
        XCTAssertEqual(model.displayRows.map(\.value), [1, 2, 3])
        XCTAssertEqual(model.formattedEntry, "4")
        model.calculate("-")
        XCTAssertEqual(model.displayRows.map(\.value), [1, 2, -1])
    }

    func testDuplicateRowsKeepIdentityAfterMoveAndDelete() {
        let model = CalculatorModel(stack: [4, 7, 7])
        let rows = model.displayRows
        XCTAssertNotEqual(rows[0].id, rows[1].id)
        model.moveRows(from: [0], to: 3)
        XCTAssertEqual(model.displayRows, [rows[1], rows[2], rows[0]])
        model.deleteRows(at: [0])
        XCTAssertEqual(model.displayRows, [rows[2], rows[0]])
        model.calculate("-")
        XCTAssertEqual(model.stack, [-3])
    }

    func testAllMoveDestinationsMatchDisplayedOrder() {
        for mask in 1..<32 {
            let indices = IndexSet((0..<5).filter { mask & (1 << $0) != 0 })
            for destination in 0...5 {
                let model = CalculatorModel(stack: [5, 4, 3, 2, 1])
                var expected = model.displayRows
                expected.move(fromOffsets: indices, toOffset: destination)
                model.moveRows(from: indices, to: destination)
                XCTAssertEqual(model.displayRows, expected)
                XCTAssertEqual(model.stack, expected.reversed().map(\.value))
            }
        }
    }

    func testMultipleDeletesAndStaleOffsets() {
        let model = CalculatorModel(stack: [5, 4, 3, 2, 1])
        let rows = model.displayRows
        model.deleteRows(at: [0, 2, 4])
        model.deleteRows(at: [0, 2])
        model.moveRows(from: [0], to: 3)
        XCTAssertEqual(model.displayRows, [rows[1], rows[3]])
        XCTAssertEqual(model.stack, [4, 2])
    }

    func testIDsAcrossSwapDropAndClear() {
        let model = CalculatorModel(stack: [2, 1])
        let rows = model.displayRows
        model.inputDigits("3")
        model.swapXY()
        XCTAssertEqual(model.displayRows.map(\.value), [1, 3, 2])
        XCTAssertEqual(model.displayRows.last, rows.last)
        model.drop()
        model.drop()
        XCTAssertEqual(model.displayRows, [rows[0]])
        model.clearAll()
        XCTAssertTrue(model.displayRows.isEmpty)
    }

    func testResultFormatting() {
        let model = CalculatorModel()
        XCTAssertEqual(model.formattedNumber(12345), "12,345")
        XCTAssertEqual(model.formattedNumber(Decimal(2) / 3), "0.6666667")
    }
}

@MainActor
final class CalculatorToolsTests: XCTestCase {
    func testSignAndDecimalEntry() {
        let model = CalculatorModel()
        model.toggleSign()
        model.inputDigits("2")
        model.inputDecimalPoint()
        model.inputDigits("5")
        model.inputDigits("0")
        XCTAssertEqual(model.formattedEntry, "-2.50")
        model.enter()
        model.toggleSign()
        model.calculate("+")
        XCTAssertEqual(model.stack, [0])
        model.clearAll()
        model.inputDigits("4")
        model.toggleSign()
        model.deleteLastCharacter()
        XCTAssertEqual(model.entry, "")
    }

    func testUndoOnlyOnceAndIgnoreInvalidActions() {
        let model = CalculatorModel(stack: [9, 2])
        let rows = model.displayRows
        model.deleteRows(at: [0])
        model.calculate("+")
        model.undo()
        XCTAssertEqual(model.displayRows, rows)
        XCTAssertFalse(model.canUndo)
        model.inputDigits("3")
        model.enter()
        model.clearAll()
        model.undo()
        XCTAssertEqual(model.stack, [3, 9, 2])
        XCTAssertTrue(model.shouldReplaceEntry)
        model.undo()
        XCTAssertEqual(model.entry, "3")
    }

    func testHistoryAndRecall() {
        let model = CalculatorModel(stack: [3, 10])
        model.calculate("-")
        XCTAssertEqual(model.history.first?.left, 10)
        XCTAssertEqual(model.history.first?.right, 3)
        XCTAssertEqual(model.history.first?.result, 7)
        model.undo()
        XCTAssertTrue(model.history.isEmpty)
        model.calculate("-")
        model.toggleSign()
        XCTAssertEqual(model.stack, [-7])
        model.recall(7)
        XCTAssertEqual(model.stack, [7, -7])
        model.undo()
        XCTAssertEqual(model.stack, [-7])
    }

    func testSettingsInput() {
        XCTAssertEqual(FactorSettings.number("3,305"), Decimal(3305) / 1000)
        for invalid in ["-1", "1.2.3", "3a", ""] {
            XCTAssertNil(FactorSettings.number(invalid))
        }
    }

    func testCopyTextKeepsPrecisionAndUndo() {
        let model = CalculatorModel(stack: [3, 1, 12345])
        model.calculate("/")
        XCTAssertEqual(model.displayRows.first?.copyText, "12345")
        XCTAssertEqual(model.displayRows.last?.copyText, (Decimal(1) / 3).description)
        XCTAssertNotEqual(model.displayRows.last?.copyText, "0.3333333")
        model.undo()
        XCTAssertEqual(model.stack, [3, 1, 12345])
        for digit in "1234" { model.inputDigits(String(digit)) }
        model.toggleSign()
        model.inputDecimalPoint()
        model.inputDigits("00")
        XCTAssertEqual(model.entryCopyText, "-1234.00")
        model.undo()
        XCTAssertEqual(model.entryCopyText, "-1234.")
    }
}

@MainActor
final class PersistenceTests: XCTestCase {
    func testRestartAndHistoryDeletion() throws {
        let name = UUID().uuidString
        let store = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        let first = CalculatorModel(stack: [3, 1], defaults: store)
        first.calculate("/")
        first.inputDigits("2")
        first.calculate("+")
        first.inputDigits("4")
        first.toggleSign()
        first.inputDecimalPoint()
        first.inputDigits("00")
        first.enter()
        let next = CalculatorModel(defaults: store)
        XCTAssertEqual(next.stack, first.stack)
        XCTAssertEqual(next.entry, "-4.00")
        XCTAssertTrue(next.shouldReplaceEntry)
        XCTAssertEqual(next.history.map(\.id), first.history.map(\.id))
        XCTAssertEqual(next.history.last?.result, Decimal(1) / 3)
        next.inputDigits("9")
        XCTAssertEqual(next.entry, "9")
        next.deleteHistory(id: try XCTUnwrap(first.history.first?.id))
        XCTAssertEqual(CalculatorModel(defaults: store).history.count, 1)
        next.clearAll()
        next.deleteHistory()
        next.undo()
        let final = CalculatorModel(defaults: store)
        XCTAssertTrue(final.history.isEmpty)
        XCTAssertEqual(final.stack, first.stack)
        XCTAssertEqual(final.entry, "9")
    }

    func testPreferencesAndLimit() throws {
        let name = UUID().uuidString
        let store = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        let model = CalculatorModel(stack: [1234], defaults: store)
        model.configure(digits: 2, grouping: false, haptics: false)
        for _ in 0..<101 {
            model.inputDigits("1")
            model.calculate("+")
        }
        let restored = CalculatorModel(defaults: store)
        XCTAssertEqual(restored.history.count, 100)
        XCTAssertEqual(restored.history.first?.result, 1335)
        XCTAssertEqual(restored.history.last?.result, 1236)
        XCTAssertEqual(restored.formattedNumber(Decimal(1234567) / 1000), "1234.57")
        XCTAssertFalse(restored.haptics)
    }
}
