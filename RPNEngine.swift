import Foundation

/// X は stack[0]。ENTER直後は同じ数値が入力欄にも残る。
struct RPNEngine: Equatable, Codable {
    enum Operation: String, Codable {
        case add = "+", subtract = "-", multiply = "*", divide = "/"
    }

    enum Action {
        case toggleSign, inputDigits(String), inputDecimalPoint, enter, deleteLastCharacter, drop, clearAll
        case calculate(Operation), swapXY, commitEntry, insertTaxFactor, insertTsuboFactor
        case move(IndexSet, to: Int), remove(IndexSet), factor(Decimal), recall(Decimal)
    }

    enum Failure: Error {
        case insufficientOperands, invalidNumber, divisionByZero, outOfRange
        case invalidKey, invalidSelection
    }

    private(set) var entry = ""
    private(set) var stack: [Decimal]
    private(set) var shouldReplaceEntry = false

    init(stack: [Decimal] = []) {
        self.stack = stack
    }

    var canCalculate: Bool { stack.count >= (entry.isEmpty ? 2 : 1) }

    // すべての検証を変更前に済ませ、失敗した場合は状態を維持する。
    mutating func apply(_ action: Action) throws {
        switch action {
        case .toggleSign:
            if !entry.isEmpty {
                shouldReplaceEntry = false
                if entry.first == "-" { entry.removeFirst() }
                else { entry.insert("-", at: entry.startIndex) }
            } else if !stack.isEmpty {
                stack[0] = -stack[0]
            } else {
                entry = "-0"
            }
        case .inputDigits(let digits):
            guard digits == "00" || (digits.utf8.count == 1 && digits.utf8.allSatisfy({ (48...57).contains($0) })) else {
                throw Failure.invalidKey
            }
            if shouldReplaceEntry {
                shouldReplaceEntry = false
                entry = digits
            } else if entry == "0" || entry == "-0" {
                guard digits != "0", digits != "00" else { throw Failure.invalidKey }
                entry = (entry.hasPrefix("-") ? "-" : "") + digits
            } else {
                entry += digits
            }
        case .inputDecimalPoint:
            if shouldReplaceEntry || entry.isEmpty {
                shouldReplaceEntry = false
                entry = "0."
            } else {
                guard !entry.contains(".") else { throw Failure.invalidKey }
                entry.append(".")
            }
        case .enter:
            if entry.isEmpty {
                guard let first = stack.first else { throw Failure.insufficientOperands }
                stack.insert(first, at: 0)
            } else {
                guard let value = entryValue else { throw Failure.invalidNumber }
                stack.insert(value, at: 0)
                shouldReplaceEntry = true
            }
        case .deleteLastCharacter:
            guard !entry.isEmpty else { throw Failure.invalidKey }
            shouldReplaceEntry = false
            entry.removeLast()
            if entry == "-" { clearEntry() }
        case .drop:
            if !entry.isEmpty { clearEntry() }
            else if !stack.isEmpty { stack.removeFirst() }
            else { throw Failure.insufficientOperands }
        case .clearAll:
            guard !stack.isEmpty || !entry.isEmpty else { throw Failure.invalidKey }
            self = RPNEngine()
        case .commitEntry:
            try commitEntry()
        case .swapXY:
            guard canCalculate else { throw Failure.insufficientOperands }
            try commitEntry()
            stack.swapAt(0, 1)
        case .calculate(let operation):
            try calculate(operation)
        case .factor(let value):
            guard !value.isNaN, value > 0 else { throw Failure.invalidNumber }
            try setConstant(NSDecimalNumber(decimal: value).stringValue)
        case .recall(let value):
            guard !value.isNaN else { throw Failure.invalidNumber }
            if !shouldReplaceEntry { try commitEntry() }
            clearEntry()
            stack.insert(value, at: 0)
        case .insertTaxFactor:
            try setConstant("1.1")
        case .insertTsuboFactor:
            try setConstant("3.305")
        case .remove(let indices):
            try validate(indices)
            for index in indices.reversed() { stack.remove(at: index) }
        case .move(let indices, let destination):
            guard (0...stack.count).contains(destination) else { throw Failure.invalidSelection }
            try validate(indices)
            // SwiftUI の移動先は削除前の位置で渡される。
            let insertion = destination - indices.count(in: 0..<destination)
            let moved = indices.map { stack[$0] }
            for index in indices.reversed() { stack.remove(at: index) }
            stack.insert(contentsOf: moved, at: insertion)
        }
    }

    private func validate(_ indices: IndexSet) throws {
        guard indices.allSatisfy(stack.indices.contains) else { throw Failure.invalidSelection }
    }

    private mutating func clearEntry() {
        entry = ""
        shouldReplaceEntry = false
    }

    private mutating func commitEntry() throws {
        guard !entry.isEmpty else { return }
        guard let value = entryValue else { throw Failure.invalidNumber }
        stack.insert(value, at: 0)
        clearEntry()
    }

    private mutating func setConstant(_ value: String) throws {
        if !shouldReplaceEntry { try commitEntry() }
        shouldReplaceEntry = false
        entry = value
    }

    // Decimal(string:) が長い入力を黙って丸めた場合も確定しない。
    var entryValue: Decimal? {
        guard let value = Decimal(string: entry, locale: Locale(identifier: "en_US_POSIX")),
              !value.isNaN else { return nil }
        let parts = entry.drop(while: { $0 == "-" }).split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count <= 2 else { return nil }
        let integer = parts[0].drop(while: { $0 == "0" })
        var normalized = integer.isEmpty ? "0" : String(integer)
        if parts.count == 2 {
            var fraction = parts[1]
            while fraction.last == "0" { fraction.removeLast() }
            if !fraction.isEmpty { normalized += "." + fraction }
        }
        if entry.hasPrefix("-") && normalized != "0" { normalized = "-" + normalized }
        return NSDecimalNumber(decimal: value).stringValue == normalized ? value : nil
    }

    private mutating func calculate(_ operation: Operation) throws {
        guard canCalculate else { throw Failure.insufficientOperands }
        let usesStackOnly = entry.isEmpty
        guard var rightOperand = usesStackOnly ? stack.first : entryValue else { throw Failure.invalidNumber }
        var leftOperand = stack[usesStackOnly ? 1 : 0]
        var result = Decimal.zero
        let status: Decimal.CalculationError
        switch operation {
        case .add: status = NSDecimalAdd(&result, &leftOperand, &rightOperand, .plain)
        case .subtract: status = NSDecimalSubtract(&result, &leftOperand, &rightOperand, .plain)
        case .multiply: status = NSDecimalMultiply(&result, &leftOperand, &rightOperand, .plain)
        case .divide:
            guard rightOperand != 0 else { throw Failure.divisionByZero }
            status = NSDecimalDivide(&result, &leftOperand, &rightOperand, .plain)
        }
        // 1÷3 のような通常の丸めは許容し、失敗時はスタックを消費しない。
        guard (status == .noError || status == .lossOfPrecision), !result.isNaN else {
            throw Failure.outOfRange
        }
        stack.replaceSubrange(0..<(usesStackOnly ? 2 : 1), with: [result])
        clearEntry()
    }
}
