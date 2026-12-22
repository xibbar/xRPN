import SwiftUI

/// 画面への状態通知と警告フィードバックを担当する。
@MainActor
final class CalculatorModel: ObservableObject {
    @Published private var engine: RPNEngine
    private let feedbackGenerator = UINotificationFeedbackGenerator()

    init(stack: [Decimal] = []) {
        engine = RPNEngine(stack: stack)
    }

    var entry: String { engine.entry }
    var stack: [Decimal] { engine.stack }
    var shouldReplaceEntry: Bool { engine.shouldReplaceEntry }

    @discardableResult
    private func send(_ action: RPNEngine.Action) -> Bool {
        do {
            try engine.apply(action)
            return true
        } catch {
            feedbackGenerator.notificationOccurred(.warning)
            return false
        }
    }

    var canCalculate: Bool { engine.canCalculate }

    func calculate(_ symbol: String) {
        guard let operation = RPNEngine.Operation(rawValue: symbol) else {
            feedbackGenerator.notificationOccurred(.warning)
            return
        }
        send(.calculate(operation))
    }

    func inputDigits(_ digits: String) { send(.inputDigits(digits)) }
    func enter() { send(.enter) }
    func inputDecimalPoint() { send(.inputDecimalPoint) }
    func clearAll() { send(.clearAll) }
    func drop() { send(.drop) }
    func deleteLastCharacter() { send(.deleteLastCharacter) }
    func swapXY() { send(.swapXY) }
    func insertTaxFactor() { send(.insertTaxFactor) }
    func insertTsuboFactor() { send(.insertTsuboFactor) }
    func commitEntry() -> Bool { send(.commitEntry) }
    func move(_ indices: IndexSet, to destination: Int) { send(.move(indices, to: destination)) }
    func remove(_ indices: IndexSet) { send(.remove(indices)) }

    var formattedEntry: String {
        guard !entry.isEmpty else { return "" }
        let integer = entry.prefix(while: { $0 != "." })
        let digits = integer.drop(while: { $0 == "0" })
        var display = digits.isEmpty ? "0" : ""
        let count = digits.count
        for (index, digit) in digits.enumerated() {
            if index > 0 && (count - index).isMultiple(of: 3) { display.append(",") }
            display.append(digit)
        }
        return display + entry[integer.endIndex...]
    }
}
