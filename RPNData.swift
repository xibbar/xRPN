//
//  RPNData.swift
//  xRPN
//
//  Created by 藤岡岳之 on 2022/01/27.
//

import SwiftUI


struct RPNData_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}

class RPNData: ObservableObject {
    @Published var enterringString: String = ""
    @Published var stackNumbers: [Decimal] = []
    @Published var newEnterring: Bool = false
    let generator = UINotificationFeedbackGenerator()

    // Decimal(string:) が長い入力を黙って丸めた場合も確定しない。
    private var enterringNumber: Decimal? {
        guard let value = Decimal(string: enterringString, locale: Locale(identifier: "en_US_POSIX")),
              !value.isNaN else { return nil }
        let parts = enterringString.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count <= 2 else { return nil }
        let integer = parts[0].drop(while: { $0 == "0" })
        var normalized = integer.isEmpty ? "0" : String(integer)
        if parts.count == 2 {
            var fraction = parts[1]
            while fraction.last == "0" { fraction.removeLast() }
            if !fraction.isEmpty { normalized += "." + fraction }
        }
        return NSDecimalNumber(decimal: value).stringValue == normalized ? value : nil
    }

    private func warn() {
        generator.notificationOccurred(.warning)
    }

    private func clearEntry() {
        enterringString = ""
        newEnterring = false
    }

    func fourOperatable() -> Bool {
        stackNumbers.count >= (enterringString.isEmpty ? 2 : 1)
    }

    func fourOperate(_ operation: String) {
        guard fourOperatable() else { return warn() }
        let fromStack = enterringString.isEmpty
        guard var rhs = fromStack ? stackNumbers.first : enterringNumber else { return warn() }
        var lhs = stackNumbers[fromStack ? 1 : 0]
        var result = Decimal.zero
        let status: Decimal.CalculationError
        switch operation {
        case "+": status = NSDecimalAdd(&result, &lhs, &rhs, .plain)
        case "-": status = NSDecimalSubtract(&result, &lhs, &rhs, .plain)
        case "*": status = NSDecimalMultiply(&result, &lhs, &rhs, .plain)
        case "/":
            guard rhs != 0 else { return warn() }
            status = NSDecimalDivide(&result, &lhs, &rhs, .plain)
        default: return warn()
        }
        // 1÷3 のような通常の丸めは許容し、失敗時はスタックを消費しない。
        guard (status == .noError || status == .lossOfPrecision), !result.isNaN else {
            return warn()
        }
        stackNumbers.replaceSubrange(0..<(fromStack ? 2 : 1), with: [result])
        clearEntry()
    }

    func reset() {
        clearEntry()
        stackNumbers.removeAll()
    }

    func enterringStringWithDelimiter() -> String {
        guard !enterringString.isEmpty else { return "" }
        let integer = enterringString.prefix(while: { $0 != "." })
        let digits = integer.drop(while: { $0 == "0" })
        var display = digits.isEmpty ? "0" : ""
        let count = digits.count
        for (index, digit) in digits.enumerated() {
            if index > 0 && (count - index).isMultiple(of: 3) { display.append(",") }
            display.append(digit)
        }
        return display + enterringString[integer.endIndex...]
    }

    func allClear() {
        if stackNumbers.isEmpty && enterringString.isEmpty { warn() }
        reset()
    }

    // 編集・交換時は入力を積んでから入力欄を消す。失敗時はどちらも維持する。
    func commitEntry() -> Bool {
        if enterringString.isEmpty { return true }
        guard let number = enterringNumber else {
            warn()
            return false
        }
        stackNumbers.insert(number, at: 0)
        clearEntry()
        return true
    }

    private func constant(_ value: String) {
        if !newEnterring && !commitEntry() { return }
        newEnterring = false
        enterringString = value
    }

    func tsubo() { constant("3.305") }
    func tax() { constant("1.1") }

    func xy_trade() {
        guard fourOperatable() else { return warn() }
        guard commitEntry() else { return }
        stackNumbers.swapAt(0, 1)
    }

    func dot() {
        if newEnterring || enterringString.isEmpty {
            newEnterring = false
            enterringString = "0."
        } else if enterringString.contains(".") {
            warn()
        } else {
            enterringString.append(".")
        }
    }

    func enter() {
        if enterringString.isEmpty {
            guard let first = stackNumbers.first else { return warn() }
            stackNumbers.insert(first, at: 0)
            return
        }
        guard let number = enterringNumber else { return warn() }
        stackNumbers.insert(number, at: 0)
        newEnterring = true
    }

    func number(_ num: String) {
        if newEnterring {
            newEnterring = false
            enterringString = num
        } else if enterringString == "0" {
            if num == "0" || num == "00" { return warn() }
            enterringString = num
        } else {
            enterringString += num
        }
    }

    func deleteLeft() {
        guard !enterringString.isEmpty else { return warn() }
        newEnterring = false
        enterringString.removeLast()
    }

    func drop() {
        if !enterringString.isEmpty {
            clearEntry()
        } else if !stackNumbers.isEmpty {
            stackNumbers.removeFirst()
        } else {
            warn()
        }
    }
}
